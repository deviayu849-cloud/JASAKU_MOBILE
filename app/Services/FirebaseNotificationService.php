<?php

namespace App\Services;

use Kreait\Firebase\Factory;
use Kreait\Firebase\Messaging\AndroidConfig;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;
use RuntimeException;

class FirebaseNotificationService
{
    public function sendToToken(
        string $token,
        string $title,
        string $body
    ): array {
        $factory = (new Factory())->withServiceAccount($this->resolveServiceAccount());
        $messaging = $factory->createMessaging();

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

    /**
     * Resolve Firebase Service Account from FIREBASE_CREDENTIALS_JSON (cloud hosting)
     * or local file path configured in services.firebase.credentials.
     *
     * @return array<string, mixed>|string
     */
    private function resolveServiceAccount(): array|string
    {
        $rawJson = config('services.firebase.credentials_json');
        if (is_string($rawJson) && trim($rawJson) !== '') {
            $trimmed = trim($rawJson);
            $decoded = json_decode($trimmed, true);

            // Also support base64-encoded JSON string for cloud env panels
            if (!is_array($decoded)) {
                $base64Decoded = base64_decode($trimmed, true);
                if (is_string($base64Decoded)) {
                    $decoded = json_decode($base64Decoded, true);
                }
            }

            if (is_array($decoded) && !empty($decoded['private_key'])) {
                return $decoded;
            }

            throw new RuntimeException('Format FIREBASE_CREDENTIALS_JSON tidak valid.');
        }

        $credentialsPath = (string) config('services.firebase.credentials', 'storage/app/firebase/service-account.json');
        $fullPath = is_file($credentialsPath) ? $credentialsPath : base_path($credentialsPath);

        if (!is_file($fullPath)) {
            throw new RuntimeException('File kredensial Firebase tidak ditemukan.');
        }

        return $fullPath;
    }
}
