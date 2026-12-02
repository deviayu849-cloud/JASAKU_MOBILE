<?php

namespace App\Services\Ai;

use App\Models\AiChatTurn;
use App\Models\AiConversation;
use App\Models\Service;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Throwable;

class ChatService
{
    public function __construct(private ChatProvider $provider, private ChatPrompt $prompt) {}

    public function send(User $user, string $conversationId, string $requestId, string $message): AiChatTurn
    {
        // Serialize quota reservations across all conversations belonging to this user.
        $lease = (string) Str::uuid();
        [$turn, $conversation] = DB::transaction(function () use ($user, $conversationId, $requestId, $message, $lease) {
            User::whereKey($user->id)->lockForUpdate()->firstOrFail();
            $conversation = AiConversation::where('user_id', $user->id)->lockForUpdate()->findOrFail($conversationId);
            $turn = $conversation->turns()->where('request_id', $requestId)->first();
            if ($turn) {
                abort_unless(hash_equals($turn->user_message, $message), 409, 'ID request telah digunakan untuk pesan lain.');
                if ($turn->status === 'completed') {
                    return [$turn, $conversation];
                }
            }
            abort_if($conversation->busy_until?->isFuture(), 409, 'Pesan sebelumnya masih diproses.');
            abort_if($conversation->turns()->count() >= config('ai.max_turns') && ! $turn, 422, 'Batas percakapan tercapai. Mulai percakapan baru.');
            $usage = DB::table('ai_daily_usage')->where('user_id', $user->id)->where('day', today()->toDateString());
            $today = $usage->value('requests') ?? 0;
            abort_if($today >= config('ai.daily_requests'), 429, 'Batas konsultasi harian tercapai.');
            abort_if($turn && $turn->attempts >= 3, 409, 'Batas percobaan request tercapai.');
            $settings = $this->provider->configuration();
            DB::table('ai_daily_usage')->updateOrInsert(
                ['user_id' => $user->id, 'day' => today()->toDateString()],
                ['requests' => $today + 1]
            );
            $conversation->turns()->where('status', 'processing')->update(['status' => 'failed', 'error_code' => 'expired']);
            if ($turn) {
                $turn->refresh();
            }
            $attributes = [
                'user_message' => $message,
                'provider' => $settings['name'],
                'model' => $settings['model'],
                'prompt_version' => ChatPrompt::VERSION,
                'status' => 'processing',
                'error_code' => null,
                'attempts' => $turn ? $turn->attempts + 1 : 1,
            ];
            if ($turn) {
                $turn->fill($attributes)->save();
            } else {
                $turn = $conversation->turns()->create(['request_id' => $requestId] + $attributes);
            }
            $conversation->update(['lease' => $lease, 'busy_until' => now()->addSeconds(60)]);

            return [$turn, $conversation];
        });
        if ($turn->status === 'completed') {
            return $turn;
        }

        try {
            $catalog = Service::orderBy('id')->limit(40)->get(['id', 'name', 'description', 'price', 'duration_minutes'])
                ->map(fn ($service) => [
                    'id' => $service->id,
                    'name' => mb_substr($service->name, 0, 120),
                    'description' => mb_substr($service->description ?? '', 0, 250),
                    'price' => $service->price,
                    'duration_minutes' => $service->duration_minutes,
                ]);
            $messages = [['role' => 'user', 'content' => json_encode(['catalog_data' => $catalog], JSON_THROW_ON_ERROR)]];
            $history = $conversation->turns()->where('status', 'completed')->latest('id')->limit(6)->get()->reverse();
            foreach ($history as $item) {
                $messages[] = ['role' => 'user', 'content' => $item->user_message];
                $messages[] = ['role' => 'assistant', 'content' => json_encode([
                    'reply' => $item->assistant_reply, 'service_ids' => $item->service_ids,
                ], JSON_THROW_ON_ERROR)];
            }
            $messages[] = ['role' => 'user', 'content' => $message];
            $answer = $this->provider->complete($this->provider->configuration(), $this->prompt->system(), $messages);
            // Only recommendations belonging to the exact catalog sent to the provider are accepted.
            if (array_diff($answer['service_ids'], $catalog->pluck('id')->all())) {
                throw new \RuntimeException('invalid_service_ids');
            }
            DB::transaction(function () use ($conversation, $turn, $lease, $answer) {
                $current = AiConversation::lockForUpdate()->find($conversation->id);
                abort_unless($current && $current->lease === $lease, 409, 'Percakapan berubah. Muat ulang riwayat.');
                $turn->update([
                    'assistant_reply' => $answer['reply'],
                    'service_ids' => $answer['service_ids'],
                    'input_tokens' => $answer['input_tokens'],
                    'output_tokens' => $answer['output_tokens'],
                    'status' => 'completed',
                ]);
                $current->update(['lease' => null, 'busy_until' => null]);
            });
        } catch (Throwable $error) {
            DB::transaction(function () use ($conversation, $turn, $lease) {
                $current = AiConversation::lockForUpdate()->find($conversation->id);
                if ($current && $current->lease === $lease) {
                    $turn->update(['status' => 'failed', 'error_code' => 'provider_unavailable']);
                    $current->update(['lease' => null, 'busy_until' => null]);
                }
            });
            // Never log provider bodies, exception messages, user content or credentials.
            Log::warning('ai.chat.failed', ['provider' => $turn->provider, 'error_type' => class_basename($error)]);
            abort(503, 'Asisten AI sedang tidak tersedia. Coba lagi nanti.');
        }

        return $turn->fresh();
    }
}
