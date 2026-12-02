<?php

namespace Database\Seeders;

use App\Models\Booking;
use App\Models\Invoice;
use Carbon\Carbon;
use Illuminate\Database\Seeder;

class InvoiceSeeder extends Seeder
{
    public function run(): void
    {
        $testNotes = [
            'Pemesanan untuk pengujian invoice unpaid',
            'Pemesanan untuk pengujian invoice overdue',
            'Pemesanan untuk pengujian invoice upcoming due',
            'Pemesanan untuk pengujian invoice soon due',
        ];

        $bookings = Booking::with('service')
            ->whereIn('notes', $testNotes)
            ->whereDoesntHave('invoice')
            ->orderBy('id')
            ->get();

        $counter = 1;

        foreach ($bookings as $booking) {
            // Lewati booking jika layanan tidak ditemukan.
            if (!$booking->service) {
                continue;
            }

            $subtotal = $booking->service->price;
            $tax = $subtotal * 0.1;
            $total = $subtotal + $tax;

            if ($counter === 1) {
                $dueDate = Carbon::now()->addDays(7);
                $status = 'issued';
            } elseif ($counter === 2) {
                $dueDate = Carbon::now()->subDays(5);
                $status = 'overdue';
            } elseif ($counter === 3) {
                $dueDate = Carbon::now()->addDays(2);
                $status = 'issued';
            } else {
                $dueDate = Carbon::now()->addDays(1);
                $status = 'issued';
            }

            $invoiceNumber = 'INV-' . Carbon::now()->format('Ymd') . '-' .
                str_pad($counter, 3, '0', STR_PAD_LEFT);

            Invoice::firstOrCreate(
                ['booking_id' => $booking->id],
                [
                    'invoice_number' => $invoiceNumber,
                    'subtotal' => $subtotal,
                    'tax' => $tax,
                    'total' => $total,
                    'status' => $status,
                    'due_date' => $dueDate,
                    'paid_date' => null,
                ]
            );

            $counter++;
        }
    }
}
