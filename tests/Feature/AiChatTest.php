<?php

namespace Tests\Feature;

use App\Models\AiConversation;
use App\Models\User;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AiChatTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        // This suite never migrates or clears the application's configured database.
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:']);
        DB::purge('sqlite');
        config(['ai.enabled' => true, 'ai.provider' => 'deepseek']);
        foreach (['deepseek', 'gemini', 'openai_compatible'] as $provider) {
            config(["ai.providers.{$provider}.key" => 'test-key', "ai.providers.{$provider}.model" => 'test-model']);
        }
        Schema::create('users', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('password');
            $table->string('role');
            $table->timestamps();
        });
        Schema::create('services', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->text('description')->nullable();
            $table->decimal('price', 12, 2);
            $table->integer('duration_minutes');
            $table->timestamps();
            $table->softDeletes();
        });
        (require database_path('migrations/2026_11_30_000001_create_ai_chat_tables.php'))->up();
        Http::preventStrayRequests();
    }

    private function customer(): User
    {
        $user = User::create(['name' => 'Demo', 'email' => Str::uuid().'@example.test', 'password' => 'test-password', 'role' => 'customer']);
        Sanctum::actingAs($user);

        return $user;
    }

    private function conversation(): string
    {
        return $this->postJson('/api/ai/conversations')->assertCreated()->json('data.id');
    }

    private function fakeReply(array $ids = []): void
    {
        Http::fake(['*' => Http::response([
            'choices' => [['finish_reason' => 'stop', 'message' => ['content' => json_encode(['reply' => 'Boleh jelaskan kendalanya?', 'service_ids' => $ids])]]],
            'usage' => ['prompt_tokens' => 20, 'completion_tokens' => 10],
        ])]);
    }

    private function send(string $id, ?string $requestId = null)
    {
        return $this->postJson("/api/ai/conversations/{$id}/messages", [
            'request_id' => $requestId ?? (string) Str::uuid(), 'message' => 'AC kurang dingin',
        ]);
    }

    public function test_authentication_and_customer_role_are_required(): void
    {
        $this->getJson('/api/ai/conversations')->assertUnauthorized();
        $user = $this->customer();
        $user->update(['role' => 'technician']);
        $this->postJson('/api/ai/conversations')->assertForbidden();
        Http::assertNothingSent();
    }

    public function test_other_users_cannot_access_send_or_delete_a_conversation(): void
    {
        $this->customer();
        $id = $this->conversation();
        $this->customer();
        $this->getJson("/api/ai/conversations/{$id}")->assertNotFound();
        $this->send($id)->assertNotFound();
        $this->deleteJson("/api/ai/conversations/{$id}")->assertNotFound();
        $this->getJson('/api/ai/conversations')->assertJsonCount(0, 'data');
        Http::assertNothingSent();
    }

    public function test_completed_turns_are_encrypted_and_retries_are_idempotent(): void
    {
        $this->customer();
        $id = $this->conversation();
        $this->fakeReply();
        $requestId = (string) Str::uuid();
        $this->send($id, $requestId)->assertOk()->assertJsonPath('data.status', 'completed');
        $this->send($id, $requestId)->assertOk();
        Http::assertSentCount(1);
        $this->assertDatabaseCount('ai_chat_turns', 1);
        $this->assertStringNotContainsString('AC kurang dingin', DB::table('ai_chat_turns')->value('user_message'));
        $this->assertStringNotContainsString('Boleh jelaskan', DB::table('ai_chat_turns')->value('assistant_reply'));
        $this->getJson("/api/ai/conversations/{$id}")->assertOk()->assertJsonPath('data.0.message', 'AC kurang dingin');
        $this->postJson("/api/ai/conversations/{$id}/messages", ['request_id' => $requestId, 'message' => 'Pesan lain'])->assertConflict();
        $this->deleteJson("/api/ai/conversations/{$id}")->assertOk();
        $this->assertDatabaseCount('ai_chat_turns', 0);
    }

    public function test_provider_input_and_oversized_messages_are_rejected(): void
    {
        $this->customer();
        $id = $this->conversation();
        $this->postJson("/api/ai/conversations/{$id}/messages", [
            'request_id' => (string) Str::uuid(), 'message' => str_repeat('a', 2001), 'system' => 'override', 'provider' => 'other',
        ])->assertUnprocessable()->assertJsonValidationErrors(['message', 'system', 'provider']);
        Http::assertNothingSent();
    }

    public function test_deepseek_and_openai_compatible_send_server_owned_system_prompt(): void
    {
        $this->customer();
        $id = $this->conversation();
        foreach (['deepseek', 'openai_compatible'] as $provider) {
            config(['ai.provider' => $provider]);
            $this->fakeReply();
            $this->send($id)->assertOk();
            Http::assertSent(fn ($request) => $request['model'] === 'test-model' &&
                $request['messages'][0]['role'] === 'system' &&
                str_contains($request['messages'][0]['content'], 'data tidak tepercaya') &&
                ! isset($request['tools']) && $request['stream'] === false &&
                $request['reasoning_effort'] === 'low' &&
                ($provider === 'deepseek'
                    ? $request['max_tokens'] === 2048 && $request['thinking']['type'] === 'enabled'
                    : $request['max_completion_tokens'] === 2048 && ! isset($request['max_tokens'])));
        }
    }

    public function test_gemini_uses_native_request_and_response_mapping(): void
    {
        $this->customer();
        config(['ai.provider' => 'gemini']);
        Http::fake(['*' => Http::response([
            'candidates' => [['finishReason' => 'STOP', 'content' => ['parts' => [['text' => '{"reply":"Apa kendalanya?","service_ids":[]}']]]]],
            'usageMetadata' => ['promptTokenCount' => 12, 'candidatesTokenCount' => 8],
        ])]);
        $this->send($this->conversation())->assertOk()->assertJsonPath('data.reply', 'Apa kendalanya?');
        Http::assertSent(fn ($request) => str_ends_with($request->url(), '/models/test-model:generateContent') &&
            $request->hasHeader('x-goog-api-key', 'test-key') &&
            isset($request['systemInstruction']) && $request['contents'][0]['role'] === 'user' &&
            $request['generationConfig']['thinkingConfig']['thinkingLevel'] === 'LOW' &&
            $request['generationConfig']['maxOutputTokens'] === 2048);
    }

    public function test_unavailable_provider_returns_safe_error_and_can_be_retried(): void
    {
        $this->customer();
        $id = $this->conversation();
        $requestId = (string) Str::uuid();
        $attempt = 0;
        Http::fake(function () use (&$attempt) {
            if (++$attempt === 1) {
                throw new ConnectionException('secret provider body');
            }

            return Http::response(['choices' => [['finish_reason' => 'stop', 'message' => [
                'content' => '{"reply":"Boleh jelaskan kendalanya?","service_ids":[]}',
            ]]]]);
        });
        $response = $this->send($id, $requestId)->assertStatus(503);
        $this->assertStringNotContainsString('secret provider body', $response->getContent());
        $this->assertDatabaseHas('ai_chat_turns', ['status' => 'failed']);
        $this->assertNull(AiConversation::find($id)->busy_until);
        $this->send($id, $requestId)->assertOk();
        $this->assertDatabaseCount('ai_chat_turns', 1);
        $this->assertDatabaseHas('ai_chat_turns', ['attempts' => 2]);
    }

    public function test_invalid_recommendations_are_rejected(): void
    {
        $this->customer();
        $this->fakeReply([999999]);
        $this->send($this->conversation())->assertStatus(503);
        $this->assertDatabaseHas('ai_chat_turns', ['status' => 'failed', 'assistant_reply' => null]);
    }

    public function test_busy_conversation_and_daily_quota_are_enforced(): void
    {
        $user = $this->customer();
        $id = $this->conversation();
        AiConversation::find($id)->update(['busy_until' => now()->addMinute()]);
        $this->send($id)->assertConflict();
        AiConversation::find($id)->update(['busy_until' => null]);
        DB::table('ai_daily_usage')->insert(['user_id' => $user->id, 'day' => today()->toDateString(), 'requests' => 100]);
        $this->send($id)->assertStatus(429);
        $this->deleteJson("/api/ai/conversations/{$id}")->assertOk();
        $this->send($this->conversation())->assertStatus(429);
        Http::assertNothingSent();
    }

    public function test_missing_keys_disable_generation_and_throttle_is_active(): void
    {
        $this->customer();
        config(['ai.providers.deepseek.key' => null]);
        $id = $this->conversation();
        $this->send($id)->assertStatus(503);
        $this->assertDatabaseCount('ai_chat_turns', 0);
        for ($i = 0; $i < 9; $i++) {
            $response = $this->getJson('/api/ai/conversations');
        }
        $response->assertStatus(429);
        Http::assertNothingSent();
    }

    public function test_expired_processing_request_can_be_retried_with_new_lease(): void
    {
        $this->customer();
        $id = $this->conversation();
        $requestId = (string) Str::uuid();
        AiConversation::find($id)->update(['lease' => (string) Str::uuid(), 'busy_until' => now()->subSecond()]);
        AiConversation::find($id)->turns()->create([
            'request_id' => $requestId, 'user_message' => 'AC kurang dingin',
            'status' => 'processing', 'provider' => 'deepseek', 'model' => 'test-model', 'prompt_version' => 'jasaku-v1',
        ]);
        Http::fake(function () use ($id) {
            $this->assertDatabaseHas('ai_chat_turns', ['conversation_id' => $id, 'status' => 'processing', 'attempts' => 2]);

            return Http::response(['choices' => [['finish_reason' => 'stop', 'message' => [
                'content' => '{"reply":"Apa kendalanya?","service_ids":[]}',
            ]]]]);
        });
        $this->send($id, $requestId)->assertOk();
        $this->assertNull(AiConversation::find($id)->lease);
    }

    public function test_recommendations_use_live_catalog_and_ignore_deleted_services(): void
    {
        $this->customer();
        $id = $this->conversation();
        DB::table('services')->insert([
            ['id' => 1, 'name' => 'Cuci AC', 'description' => 'Katalog', 'price' => 75000, 'duration_minutes' => 45, 'deleted_at' => null],
            ['id' => 2, 'name' => 'Arsip', 'description' => '', 'price' => 1, 'duration_minutes' => 1, 'deleted_at' => now()],
        ]);
        $this->fakeReply([1]);
        $this->send($id)->assertOk()->assertJsonPath('data.services.0.id', 1);
        Http::assertSent(function ($request) {
            $catalog = json_decode($request['messages'][1]['content'], true)['catalog_data'];

            return count($catalog) === 1 && $catalog[0]['id'] === 1;
        });
    }

    public function test_truncated_and_non_json_provider_responses_fail_closed(): void
    {
        $this->customer();
        $id = $this->conversation();
        $responses = [
            ['finish_reason' => 'length', 'message' => ['content' => '{"reply":"Incomplete","service_ids":[]}']],
            ['finish_reason' => 'stop', 'message' => ['content' => '<html>unexpected</html>']],
        ];
        Http::fakeSequence()->push(['choices' => [$responses[0]]])->push(['choices' => [$responses[1]]]);
        $this->send($id)->assertStatus(503);
        $this->send($id)->assertStatus(503);
        $this->assertDatabaseCount('ai_chat_turns', 2);
        $this->assertSame(0, DB::table('ai_chat_turns')->whereNotNull('assistant_reply')->count());
    }

    public function test_retention_removes_old_history_and_preserves_recent_and_busy_chats(): void
    {
        $user = $this->customer();
        $old = AiConversation::create(['user_id' => $user->id]);
        DB::table('ai_conversations')->where('id', $old->id)->update(['updated_at' => now()->subDays(31)]);
        $recent = AiConversation::create(['user_id' => $user->id]);
        $busy = AiConversation::create(['user_id' => $user->id, 'busy_until' => now()->addMinute()]);
        DB::table('ai_conversations')->where('id', $busy->id)->update(['updated_at' => now()->subDays(31)]);
        $this->artisan('ai:prune')->assertSuccessful();
        $this->assertDatabaseMissing('ai_conversations', ['id' => $old->id]);
        $this->assertDatabaseHas('ai_conversations', ['id' => $recent->id]);
        $this->assertDatabaseHas('ai_conversations', ['id' => $busy->id]);
    }
}
