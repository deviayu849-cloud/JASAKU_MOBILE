<?php

namespace App\Notifications;

use App\Models\Booking;
use App\Models\User;
use Illuminate\Notifications\Notification;

class BookingStatusNotification extends Notification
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
        $booking = $this->booking->loadMissing(['service', 'technician', 'invoice']);
        $serviceName = $booking->service?->name ?? 'Layanan';
        $techName = $booking->technician?->name ?? 'Teknisi';

        return match ($booking->status) {
            'confirmed' => [
                'title' => "Pesanan #{$booking->id} diterima",
                'message' => "{$techName} telah menerima pesanan {$serviceName} Anda dan bersiap sesuai jadwal.",
                'url' => route('customer.bookings.show', $booking),
                'booking_id' => $booking->id,
            ],
            'in_progress' => [
                'title' => "Pesanan #{$booking->id} sedang dikerjakan",
                'message' => "{$techName} sudah mulai mengerjakan layanan {$serviceName} Anda.",
                'url' => route('customer.bookings.show', $booking),
                'booking_id' => $booking->id,
            ],
            'completed' => [
                'title' => "Pesanan #{$booking->id} selesai — Siap dibayar",
                'message' => $booking->invoice
                    ? "Pengerjaan {$serviceName} selesai. Invoice {$booking->invoice->invoice_number} (Rp " . number_format((float) $booking->invoice->total, 0, ',', '.') . ") siap dibayar."
                    : "Pengerjaan {$serviceName} oleh {$techName} telah selesai.",
                'url' => $booking->invoice
                    ? route('customer.payment.checkout', $booking->invoice)
                    : route('customer.bookings.show', $booking),
                'booking_id' => $booking->id,
            ],
            'cancelled' => [
                'title' => "Pesanan #{$booking->id} dibatalkan",
                'message' => "Pesanan {$serviceName} dibatalkan." . ($booking->cancellation_reason ? " Alasan: {$booking->cancellation_reason}" : ''),
                'url' => route('customer.bookings.show', $booking),
                'booking_id' => $booking->id,
            ],
            default => [
                'title' => "Update pesanan #{$booking->id}",
                'message' => "Status pesanan {$serviceName} diperbarui menjadi " . str_replace('_', ' ', $booking->status) . '.',
                'url' => route('customer.bookings.show', $booking),
                'booking_id' => $booking->id,
            ],
        };
    }
}
