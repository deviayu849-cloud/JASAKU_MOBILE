<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TaxRemittance extends Model
{
    public const ADMIN_CHANNEL = 'DANA';
    public const ADMIN_ACCOUNT = '0895325943083';
    public const ADMIN_ACCOUNT_NAME = 'Admin JASAKU';

    protected $fillable = [
        'payment_id',
        'invoice_id',
        'booking_id',
        'technician_id',
        'cash_received',
        'service_subtotal',
        'tax_amount',
        'destination_channel',
        'destination_account',
        'transfer_reference',
        'transfer_proof',
        'notes',
        'status',
        'submitted_at',
        'verified_by',
        'verified_at',
        'rejection_reason',
    ];

    protected $casts = [
        'cash_received' => 'decimal:2',
        'service_subtotal' => 'decimal:2',
        'tax_amount' => 'decimal:2',
        'submitted_at' => 'datetime',
        'verified_at' => 'datetime',
    ];

    public function payment(): BelongsTo
    {
        return $this->belongsTo(Payment::class);
    }

    public function invoice(): BelongsTo
    {
        return $this->belongsTo(Invoice::class);
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function technician(): BelongsTo
    {
        return $this->belongsTo(Technician::class);
    }

    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }

    public static function adminChannel(): string
    {
        return self::ADMIN_CHANNEL;
    }

    public static function adminAccount(): string
    {
        return (string) env('ADMIN_PPN_DANA_NUMBER', self::ADMIN_ACCOUNT);
    }

    /**
     * Create or return existing PPN remittance record for a cash payment.
     */
    public static function ensureForCashPayment(Payment $payment): ?self
    {
        if ($payment->payment_method !== 'cash') {
            return null;
        }

        $payment->loadMissing(['invoice.booking.technician']);
        $invoice = $payment->invoice;
        $booking = $invoice?->booking;

        if (!$invoice || !$booking || !$booking->technician_id) {
            return null;
        }

        $taxAmount = (float) $invoice->tax;
        if ($taxAmount <= 0) {
            return null;
        }

        return self::firstOrCreate(
            ['payment_id' => $payment->id],
            [
                'invoice_id' => $invoice->id,
                'booking_id' => $booking->id,
                'technician_id' => $booking->technician_id,
                'cash_received' => (float) $payment->amount,
                'service_subtotal' => (float) $invoice->subtotal,
                'tax_amount' => $taxAmount,
                'destination_channel' => self::adminChannel(),
                'destination_account' => self::adminAccount(),
                'status' => 'unpaid',
            ]
        );
    }
}
