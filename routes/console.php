<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote')->hourly();

Artisan::command('ai:prune', function () {
    $cutoff = now()->subDays(max(1, (int) config('ai.retention_days', 30)));
    $count = \App\Models\AiConversation::where('updated_at', '<', $cutoff)
        ->where(function ($query) {
            $query->whereNull('busy_until')->orWhere('busy_until', '<=', now());
        })->delete();
    \Illuminate\Support\Facades\DB::table('ai_daily_usage')->where('day', '<', $cutoff->toDateString())->delete();
    $this->info("Deleted {$count} expired AI conversations.");
})->purpose('Remove expired AI conversations and usage counters')->daily();
