<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Invoice;
use App\Models\TaxRemittance;
use Carbon\Carbon;
use Illuminate\Support\Collection;

class FinancialSummaryService
{
    /**
     * Admin revenue summary (Mingguan, Bulanan, Tahunan, Total) from paid invoices.
     */
    public function adminRevenue(): array
    {
        $paidInvoices = Invoice::where('status', 'paid')
            ->select(['id', 'subtotal', 'tax', 'total', 'paid_date', 'created_at'])
            ->get();

        return $this->summarizeCollection(
            $paidInvoices,
            fn (Invoice $inv) => $inv->paid_date ?? $inv->created_at,
            fn (Invoice $inv) => (float) $inv->total,
            fn (Invoice $inv) => (float) $inv->tax
        );
    }

    /**
     * Admin pocket (Kantong Admin / PPN Masuk):
     * - Non-cash paid invoices (QRIS, Transfer Bank, E-Wallet, Credit Card, Check): PPN 10% automatically enters Admin Pocket.
     * - Cash payments: PPN 10% enters Admin Pocket once the technician's TaxRemittance is verified by Admin.
     */
    public function adminPocket(): array
    {
        $now = now();
        $weekStart = $now->copy()->startOfWeek();
        $weekEnd = $now->copy()->endOfWeek();
        $monthStart = $now->copy()->startOfMonth();
        $monthEnd = $now->copy()->endOfMonth();
        $yearStart = $now->copy()->startOfYear();
        $yearEnd = $now->copy()->endOfYear();

        $paidInvoices = Invoice::where('status', 'paid')
            ->with(['payments' => fn ($q) => $q->where('status', 'approved')->latest('id')])
            ->select(['id', 'tax', 'paid_date', 'created_at'])
            ->get();

        $nonCashEntries = collect();
        foreach ($paidInvoices as $invoice) {
            $tax = (float) $invoice->tax;
            if ($tax <= 0) {
                continue;
            }

            $latestApproved = $invoice->payments->first();
            // Exclude cash payments here (cash PPN is tracked via verified TaxRemittance)
            if ($latestApproved && $latestApproved->payment_method === 'cash') {
                continue;
            }

            $nonCashEntries->push([
                'amount' => $tax,
                'date' => $invoice->paid_date ?? $invoice->created_at,
                'source' => 'non_cash',
            ]);
        }

        $verifiedCashRemittances = TaxRemittance::where('status', 'verified')
            ->select(['id', 'tax_amount', 'verified_at', 'updated_at'])
            ->get()
            ->map(fn (TaxRemittance $r) => [
                'amount' => (float) $r->tax_amount,
                'date' => $r->verified_at ?? $r->updated_at,
                'source' => 'cash_verified',
            ]);

        $pendingCashTax = (float) TaxRemittance::whereIn('status', ['unpaid', 'pending_verification', 'rejected'])
            ->sum('tax_amount');
        $pendingCashCount = TaxRemittance::whereIn('status', ['unpaid', 'pending_verification', 'rejected'])
            ->count();

        $allPocketEntries = $nonCashEntries->concat($verifiedCashRemittances);

        $result = [
            'total' => 0.0,
            'weekly' => 0.0,
            'monthly' => 0.0,
            'yearly' => 0.0,
            'non_cash_total' => 0.0,
            'non_cash_count' => $nonCashEntries->count(),
            'cash_verified_total' => 0.0,
            'cash_verified_count' => $verifiedCashRemittances->count(),
            'cash_pending_total' => $pendingCashTax,
            'cash_pending_count' => $pendingCashCount,
            'ranges' => [
                'weekly' => $weekStart->format('d M') . ' - ' . $weekEnd->format('d M Y'),
                'monthly' => $now->translatedFormat('F Y'),
                'yearly' => 'Tahun ' . $now->year,
            ],
        ];

        foreach ($allPocketEntries as $entry) {
            $amt = (float) $entry['amount'];
            $rawDate = $entry['date'];
            $date = $rawDate instanceof Carbon ? $rawDate : ($rawDate ? Carbon::parse($rawDate) : null);

            $result['total'] += $amt;
            if ($entry['source'] === 'non_cash') {
                $result['non_cash_total'] += $amt;
            } else {
                $result['cash_verified_total'] += $amt;
            }

            if (!$date) {
                continue;
            }

            if ($date->between($weekStart, $weekEnd)) {
                $result['weekly'] += $amt;
            }
            if ($date->between($monthStart, $monthEnd)) {
                $result['monthly'] += $amt;
            }
            if ($date->between($yearStart, $yearEnd)) {
                $result['yearly'] += $amt;
            }
        }

        return $result;
    }

    /**
     * Technician earnings summary (Mingguan, Bulanan, Tahunan, Total)
     * based on completed bookings (uses invoice subtotal / technician share, fallback booking total_price).
     */
    public function technicianEarnings(int $technicianId): array
    {
        $completedBookings = Booking::where('technician_id', $technicianId)
            ->where('status', 'completed')
            ->with('invoice:id,booking_id,subtotal,tax,total,status,paid_date,created_at')
            ->get();

        return $this->summarizeCollection(
            $completedBookings,
            fn (Booking $b) => $b->invoice?->paid_date ?? $b->updated_at ?? $b->created_at,
            fn (Booking $b) => (float) ($b->invoice?->subtotal ?? $b->total_price ?? 0),
            fn (Booking $b) => (float) ($b->invoice?->tax ?? 0)
        );
    }

    /**
     * Customer expense summary (Mingguan, Bulanan, Tahunan, Total) from paid invoices.
     */
    public function customerExpenses(int $customerId): array
    {
        $bookingIds = Booking::where('customer_id', $customerId)->pluck('id');

        $paidInvoices = Invoice::whereIn('booking_id', $bookingIds)
            ->where('status', 'paid')
            ->select(['id', 'subtotal', 'tax', 'total', 'paid_date', 'created_at'])
            ->get();

        return $this->summarizeCollection(
            $paidInvoices,
            fn (Invoice $inv) => $inv->paid_date ?? $inv->created_at,
            fn (Invoice $inv) => (float) $inv->total,
            fn (Invoice $inv) => (float) $inv->tax
        );
    }

    private function summarizeCollection(
        Collection $items,
        callable $dateExtractor,
        callable $amountExtractor,
        callable $taxExtractor
    ): array {
        $now = now();
        $weekStart = $now->copy()->startOfWeek();
        $weekEnd = $now->copy()->endOfWeek();
        $monthStart = $now->copy()->startOfMonth();
        $monthEnd = $now->copy()->endOfMonth();
        $yearStart = $now->copy()->startOfYear();
        $yearEnd = $now->copy()->endOfYear();

        $buckets = [
            'weekly' => ['amount' => 0.0, 'tax' => 0.0, 'count' => 0, 'range' => $weekStart->format('d M') . ' - ' . $weekEnd->format('d M Y')],
            'monthly' => ['amount' => 0.0, 'tax' => 0.0, 'count' => 0, 'range' => $now->translatedFormat('F Y')],
            'yearly' => ['amount' => 0.0, 'tax' => 0.0, 'count' => 0, 'range' => 'Tahun ' . $now->year],
            'total' => ['amount' => 0.0, 'tax' => 0.0, 'count' => 0, 'range' => 'Sepanjang waktu'],
        ];

        foreach ($items as $item) {
            $rawDate = $dateExtractor($item);
            $date = $rawDate instanceof Carbon ? $rawDate : ($rawDate ? Carbon::parse($rawDate) : null);
            $amount = (float) $amountExtractor($item);
            $tax = (float) $taxExtractor($item);

            $buckets['total']['amount'] += $amount;
            $buckets['total']['tax'] += $tax;
            $buckets['total']['count']++;

            if (!$date) {
                continue;
            }

            if ($date->between($weekStart, $weekEnd)) {
                $buckets['weekly']['amount'] += $amount;
                $buckets['weekly']['tax'] += $tax;
                $buckets['weekly']['count']++;
            }

            if ($date->between($monthStart, $monthEnd)) {
                $buckets['monthly']['amount'] += $amount;
                $buckets['monthly']['tax'] += $tax;
                $buckets['monthly']['count']++;
            }

            if ($date->between($yearStart, $yearEnd)) {
                $buckets['yearly']['amount'] += $amount;
                $buckets['yearly']['tax'] += $tax;
                $buckets['yearly']['count']++;
            }
        }

        return $buckets;
    }
}
