<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\Notification;
use App\Models\Technician;
use App\Models\User;
use Illuminate\Support\Facades\Log;

class NotificationService
{
    /**
     * Kirim notifikasi ke User (disimpan ke database dan dikirim via Firebase Push Notification jika ada FCM token).
     */
    public static function sendToUser(?User $user, string $title, string $message, string $type = 'system'): ?Notification
    {
        if (!$user) {
            Log::warning('NotificationService: User penerima tidak ditemukan (null).');
            return null;
        }

        // 1. Simpan ke database
        $notification = Notification::create([
            'user_id' => $user->id,
            'title' => $title,
            'message' => $message,
            'type' => $type,
            'is_read' => false,
        ]);

        // 2. Kirim Firebase Push Notification jika FCM token tersedia
        if (!empty($user->fcm_token)) {
            try {
                $firebase = app(FirebaseNotificationService::class);
                $firebase->sendToToken($user->fcm_token, $title, $message);
                Log::info('NotificationService: FCM push notification berhasil dikirim.', [
                    'user_id' => $user->id,
                    'title' => $title,
                ]);
            } catch (\Throwable $e) {
                Log::error('NotificationService: Gagal mengirim FCM push notification.', [
                    'user_id' => $user->id,
                    'error' => $e->getMessage(),
                ]);
            }
        }

        return $notification;
    }

    /**
     * Kirim notifikasi ke Teknisi berdasarkan model atau ID Technician.
     */
    public static function sendToTechnician($technician, string $title, string $message, string $type = 'booking'): ?Notification
    {
        if (!$technician) {
            return null;
        }

        if (is_numeric($technician)) {
            $technician = Technician::find($technician);
        }

        if (!$technician || !$technician->user_id) {
            Log::warning('NotificationService: Data teknisi atau user_id teknisi tidak ditemukan.', [
                'technician' => $technician,
            ]);
            return null;
        }

        $user = User::find($technician->user_id);
        return self::sendToUser($user, $title, $message, $type);
    }

    /**
     * Kirim notifikasi ke Pelanggan (Customer).
     */
    public static function sendToCustomer($customer, string $title, string $message, string $type = 'booking'): ?Notification
    {
        if (!$customer) {
            return null;
        }

        if (is_numeric($customer)) {
            $customer = Customer::find($customer);
        }

        if (!$customer || empty($customer->email)) {
            Log::warning('NotificationService: Data customer atau email customer tidak ditemukan.', [
                'customer' => $customer,
            ]);
            return null;
        }

        $user = User::where('email', $customer->email)->first();
        return self::sendToUser($user, $title, $message, $type);
    }
}

