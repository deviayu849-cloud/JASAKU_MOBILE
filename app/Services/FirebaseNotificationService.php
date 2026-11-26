<?php

namespace App\Services;

use Kreait\Firebase\Factory;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;
use Kreait\Firebase\Messaging\AndroidConfig;

class FirebaseNotificationService
{
    public function sendToToken(
        string $token,
        string $title,
        string $body
    ): array {
        $credentialsPath = config('services.firebase.credentials');

        $messaging = (new Factory())
            ->withServiceAccount(base_path($credentialsPath))
            ->createMessaging();

        $message = CloudMessage::new()
            ->withTarget('token', $token)
            ->withNotification(
                Notification::create($title, $body)
            )
            ->withAndroidConfig(
                AndroidConfig::fromArray([
                    'priority' => 'high',
                    'notification' => [
                        'channel_id' => 'jasaku_notifications',
                        'sound' => 'default',
                    ],
                ])
            );

        return $messaging->send($message);
    }
}
