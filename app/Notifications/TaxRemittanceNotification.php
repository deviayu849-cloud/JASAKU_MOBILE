<?php

namespace App\Notifications;

use App\Models\TaxRemittance;
use App\Models\User;
use Illuminate\Notifications\Notification;

class TaxRemittanceNotification extends Notification
{
    public function __construct(
        private readonly TaxRemittance $remittance,
        private readonly string $event // created | submitted | verified | rejected
    ) {
    }

    public function via(User $notifiable): array
    {
        return ['database'];
    }

    public function toArray(User $notifiable): array
    {
        $remittance = $this->remittance->loadMissing(['invoice', 'technician']);
        $invoiceNumber = $remittance->invoice?->invoice_number ?? '#' . $remittance->invoice_id;
        $taxText = 'Rp ' . number_format((float) $remittance->tax_amount, 0, ',', '.');
        $techName = $remittance->technician?->name ?? 'Teknisi';
        $dest = $remittance->destination_channel . ' ' . $remittance->destination_account;

        return match ($this->event) {
            'created' => [
                'title' => "Setoran PPN Cash {$invoiceNumber}",
                'message' => "Pelanggan membayar tunai. Silakan transfer PPN 10% sebesar {$taxText} ke {$dest} dan unggah bukti transfer.",
                'url' => route('technician.tax-remittances.index'),
            ],
            'submitted' => [
                'title' => "Bukti Setoran PPN dari {$techName}",
                'message' => "{$techName} mengunggah bukti transfer PPN {$taxText} ({$invoiceNumber}) ke {$dest}. Silakan verifikasi.",
                'url' => route('admin.tax-remittances.index'),
            ],
            'verified' => [
                'title' => "Setoran PPN {$invoiceNumber} Terverifikasi",
                'message' => "Setoran PPN {$taxText} ke {$dest} telah disetujui oleh admin. Terima kasih!",
                'url' => route('technician.tax-remittances.index'),
            ],
            'rejected' => [
                'title' => "Setoran PPN {$invoiceNumber} Ditolak",
                'message' => "Bukti transfer PPN {$taxText} ditolak admin." . ($remittance->rejection_reason ? " Alasan: {$remittance->rejection_reason}" : '') . ' Silakan unggah ulang.',
                'url' => route('technician.tax-remittances.index'),
            ],
            default => [
                'title' => "Update Setoran PPN {$invoiceNumber}",
                'message' => "Status setoran PPN sebesar {$taxText} telah diperbarui.",
                'url' => $notifiable->role === 'admin'
                    ? route('admin.tax-remittances.index')
                    : route('technician.tax-remittances.index'),
            ],
        };
    }
}
