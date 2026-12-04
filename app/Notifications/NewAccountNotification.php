<?php

namespace App\Notifications;

use App\Models\User;
use Illuminate\Notifications\Notification;

class NewAccountNotification extends Notification
{
    public function __construct(private readonly User $registeredUser)
    {
    }

    public function via(User $notifiable): array
    {
        return ['database'];
    }

    public function toArray(User $notifiable): array
    {
        $role = $this->registeredUser->role === 'technician' ? 'teknisi' : 'pelanggan';
        $isRegistrant = $notifiable->is($this->registeredUser);

        return [
            'title' => $isRegistrant
                ? 'Selamat datang, ' . $this->registeredUser->name . '!'
                : 'Pendaftaran ' . $role . ' baru',
            'message' => $isRegistrant
                ? 'Akun ' . $role . ' kamu berhasil dibuat. Selamat menggunakan JasaKu!'
                : $this->registeredUser->name . ' mendaftar sebagai ' . $role . '.',
        ];
    }
}
