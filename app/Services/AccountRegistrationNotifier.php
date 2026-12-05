<?php

namespace App\Services;

use App\Models\User;
use App\Notifications\NewAccountNotification;

class AccountRegistrationNotifier
{
    public function notify(User $registeredUser): void
    {
        $notification = new NewAccountNotification($registeredUser);

        $registeredUser->notify($notification);
        $userPayload = $notification->toArray($registeredUser);
        if (!empty($userPayload['title']) && !empty($userPayload['message'])) {
            NotificationService::sendToUser(
                $registeredUser,
                (string) $userPayload['title'],
                (string) $userPayload['message'],
                'system',
                alsoWeb: false
            );
        }

        User::where('role', 'admin')->each(function (User $admin) use ($notification) {
            $admin->notify($notification);
            $adminPayload = $notification->toArray($admin);
            if (!empty($adminPayload['title']) && !empty($adminPayload['message'])) {
                NotificationService::sendToUser(
                    $admin,
                    (string) $adminPayload['title'],
                    (string) $adminPayload['message'],
                    'system',
                    alsoWeb: false
                );
            }
        });
    }
}
