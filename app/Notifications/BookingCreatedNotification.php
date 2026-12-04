<?php

namespace App\Notifications;

use App\Models\Booking;
use App\Models\User;
use Illuminate\Notifications\Notification;

class BookingCreatedNotification extends Notification
{
    public function __construct(private readonly Booking $booking)
    {
    }

    public function via(User $notifiable): array
    {
        return ['database'];
    }

    public function toArray(User $notifiable): array
    {
        $booking = $this->booking->loadMissing(['service', 'customer', 'technician']);
        $serviceName = $booking->service?->name ?? 'Layanan';
        $customerName = $booking->customer?->name ?? 'Pelanggan';
        $technicianName = $booking->technician?->name;
        $schedule = $booking->scheduled_date?->format('d/m/Y H:i') ?? '-';

        if ($notifiable->role === 'admin') {
            $techInfo = $technicianName ? " (Teknisi: {$technicianName})" : '';

            return [
                'title' => "Pemesanan baru #{$booking->id}",
                'message' => "{$customerName} memesan {$serviceName} untuk {$schedule}{$techInfo}.",
                'url' => route('bookings.show', $booking),
                'booking_id' => $booking->id,
            ];
        }

        if ($notifiable->role === 'technician') {
            return [
                'title' => "Pesanan baru untuk Anda (#{$booking->id})",
                'message' => "{$customerName} memesan {$serviceName} pada jadwal {$schedule}.",
                'url' => route('technician.bookings.show', $booking),
                'booking_id' => $booking->id,
            ];
        }

        $techStatus = $technicianName
            ? "Teknisi: {$technicianName}"
            : 'Menunggu penugasan teknisi dari admin';

        return [
            'title' => "Pemesanan #{$booking->id} berhasil dibuat",
            'message' => "Pesanan {$serviceName} untuk jadwal {$schedule} berhasil dibuat ({$techStatus}).",
            'url' => route('customer.bookings.show', $booking),
            'booking_id' => $booking->id,
        ];
    }
}
