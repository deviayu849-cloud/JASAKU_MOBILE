<?php

namespace App\Services;

use Kreait\Firebase\Factory;
use Illuminate\Support\Facades\Log;

class FirebasePushService
{
    public function sendNotification(
        string $token,
        string $title,
        string $body
    ): bool {
        try {
            $factory = (new Factory)
                ->withServiceAccount(config('firebase.credentials'));

            $messaging = $factory->createMessaging();

            $message = [
                'token' => $token,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                ],
                'android' => [
                    'notification' => [
                        'channel_id' => 'jasaku_notifications',
                    ],
                ],
            ];

            $messaging->send($message);

            return true;
        } catch (\Throwable $e) {
            Log::error('FCM gagal dikirim: ' . $e->getMessage());

            return false;
        }
    }
}
