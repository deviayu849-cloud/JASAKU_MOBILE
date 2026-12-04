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

        User::where('role', 'admin')->each(function (User $admin) use ($notification) {
            $admin->notify($notification);
        });
    }
}
