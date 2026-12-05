<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\Notification;
use App\Models\Technician;
use App\Models\User;
use App\Notifications\GeneralWebNotification;
use Illuminate\Support\Facades\Log;

class NotificationService
{
    /**
     * Kirim notifikasi ke User secara menyeluruh:
     * 1. Mobile In-App (tabel `notifications`)
     * 2. Mobile Push Notification di luar aplikasi (Firebase FCM)
     * 3. Web Lonceng Notifikasi (tabel `web_notifications`, kecuali $alsoWeb = false)
     */
    public static function sendToUser(
        ?User $user,
        string $title,
        string $message,
        string $type = 'system',
        ?string $webUrl = null,
        bool $alsoWeb = true
    ): ?Notification {
        if (!$user) {
            Log::warning('NotificationService: User penerima tidak ditemukan (null).');
            return null;
        }

        // 1. Simpan ke database Mobile In-App
        $notification = Notification::create([
            'user_id' => $user->id,
            'title' => $title,
            'message' => $message,
            'type' => $type,
            'is_read' => false,
        ]);

        // 2. Simpan ke database Web Lonceng (web_notifications) jika belum dikirim oleh Notifier Web
        if ($alsoWeb && $type !== 'logout') {
            try {
                $targetUrl = $webUrl ?? self::defaultWebUrl($user, $type);
                $user->notify(new GeneralWebNotification($title, $message, $targetUrl, $type));
            } catch (\Throwable $e) {
                Log::warning('NotificationService: Gagal menyimpan notifikasi web.', [
                    'user_id' => $user->id,
                    'error' => $e->getMessage(),
                ]);
            }
        }

        // 3. Kirim Firebase Push Notification ke HP jika FCM token tersedia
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
     * Tentukan tautan tujuan di Web berdasarkan role & jenis notifikasi.
     */
    private static function defaultWebUrl(User $user, string $type): ?string
    {
        try {
            $role = $user->role;
            return match ($type) {
                'payment' => match ($role) {
                    'admin' => route('payments.pending'),
                    'technician' => route('technician.earnings.index'),
                    default => route('customer.invoice.index'),
                },
                'tax_remittance' => match ($role) {
                    'admin' => route('admin.tax-remittances.index'),
                    'technician' => route('technician.tax-remittances.index'),
                    default => route('customer.dashboard'),
                },
                'rating' => match ($role) {
                    'technician' => route('technician.ratings.index'),
                    'admin' => route('bookings.index'),
                    default => route('customer.bookings.index'),
                },
                'booking', 'order', 'reschedule', 'cancellation', 'cancelled' => match ($role) {
                    'admin' => route('bookings.index'),
                    'technician' => route('technician.bookings.index'),
                    default => route('customer.bookings.index'),
                },
                default => match ($role) {
                    'admin' => route('dashboard'),
                    'technician' => route('technician.dashboard'),
                    default => route('customer.dashboard'),
                },
            };
        } catch (\Throwable) {
            return null;
        }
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
