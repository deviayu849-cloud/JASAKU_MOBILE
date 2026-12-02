<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('ai_daily_usage', function (Blueprint $table) {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('day');
            $table->unsignedInteger('requests')->default(0);
            $table->primary(['user_id', 'day']);
        });
        Schema::create('ai_conversations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('lease')->nullable();
            $table->timestamp('busy_until')->nullable();
            $table->timestamps();
            $table->index(['user_id', 'updated_at']);
        });

        Schema::create('ai_chat_turns', function (Blueprint $table) {
            $table->id();
            $table->foreignUuid('conversation_id')->constrained('ai_conversations')->cascadeOnDelete();
            $table->uuid('request_id');
            $table->text('user_message');
            $table->text('assistant_reply')->nullable();
            $table->json('service_ids')->nullable();
            $table->string('status', 16)->default('processing');
            $table->string('provider', 32);
            $table->string('model', 120);
            $table->string('prompt_version', 32);
            $table->unsignedInteger('attempts')->default(1);
            $table->unsignedInteger('input_tokens')->nullable();
            $table->unsignedInteger('output_tokens')->nullable();
            $table->string('error_code', 32)->nullable();
            $table->timestamps();
            $table->unique(['conversation_id', 'request_id']);
            $table->index(['conversation_id', 'status', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ai_chat_turns');
        Schema::dropIfExists('ai_conversations');
        Schema::dropIfExists('ai_daily_usage');
    }
};
