<?php

namespace App\Http\Controllers;

use App\Models\TaxRemittance;
use App\Models\User;
use App\Notifications\TaxRemittanceNotification;
use App\Services\FinancialSummaryService;
use App\Services\NotificationService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class AdminTaxRemittanceController extends Controller
{
    public function index(Request $request): View
    {
        $query = TaxRemittance::with(['technician', 'invoice', 'booking.service', 'booking.customer', 'verifier'])
            ->latest('id');

        if ($request->filled('status') && in_array($request->status, ['unpaid', 'pending_verification', 'verified', 'rejected'], true)) {
            $query->where('status', $request->status);
        }

        $remittances = $query->paginate(12)->withQueryString();

        $stats = [
            'pending_count' => TaxRemittance::where('status', 'pending_verification')->count(),
            'pending_total' => (float) TaxRemittance::where('status', 'pending_verification')->sum('tax_amount'),
            'unpaid_count' => TaxRemittance::whereIn('status', ['unpaid', 'rejected'])->count(),
            'unpaid_total' => (float) TaxRemittance::whereIn('status', ['unpaid', 'rejected'])->sum('tax_amount'),
            'verified_count' => TaxRemittance::where('status', 'verified')->count(),
            'verified_total' => (float) TaxRemittance::where('status', 'verified')->sum('tax_amount'),
        ];

        $adminChannel = TaxRemittance::adminChannel();
        $adminAccount = TaxRemittance::adminAccount();
        $adminPocket = (new FinancialSummaryService())->adminPocket();

        return view('admin.tax-remittances.index', compact(
            'remittances',
            'stats',
            'adminChannel',
            'adminAccount',
            'adminPocket'
        ));
    }

    public function verify(TaxRemittance $remittance): RedirectResponse
    {
        if ($remittance->status !== 'pending_verification') {
            return back()->with('error', 'Hanya setoran PPN dengan status Menunggu Verifikasi yang dapat disetujui.');
        }

        $remittance->update([
            'status' => 'verified',
            'verified_by' => Auth::id(),
            'verified_at' => now(),
            'rejection_reason' => null,
        ]);

        $techUser = $remittance->technician?->user
            ?? User::where('email', $remittance->technician?->email)->first();

        if ($techUser) {
            $notif = new TaxRemittanceNotification($remittance, 'verified');
            $techUser->notify($notif);
            $payload = $notif->toArray($techUser);
            if (!empty($payload['title']) && !empty($payload['message'])) {
                NotificationService::sendToUser(
                    $techUser,
                    (string) $payload['title'],
                    (string) $payload['message'],
                    'tax_remittance',
                    alsoWeb: false
                );
            }
        }

        return back()->with('success', '✓ Setoran PPN dari ' . ($remittance->technician?->name ?? 'Teknisi') . ' berhasil diverifikasi.');
    }

    public function reject(Request $request, TaxRemittance $remittance): RedirectResponse
    {
        if ($remittance->status !== 'pending_verification') {
            return back()->with('error', 'Hanya setoran PPN dengan status Menunggu Verifikasi yang dapat ditolak.');
        }

        $validated = $request->validate([
            'rejection_reason' => 'required|string|max:500',
        ], [
            'rejection_reason.required' => 'Alasan penolakan wajib diisi.',
        ]);

        $remittance->update([
            'status' => 'rejected',
            'verified_by' => Auth::id(),
            'verified_at' => now(),
            'rejection_reason' => $validated['rejection_reason'],
        ]);

        $techUser = $remittance->technician?->user
            ?? User::where('email', $remittance->technician?->email)->first();

        if ($techUser) {
            $notif = new TaxRemittanceNotification($remittance, 'rejected');
            $techUser->notify($notif);
            $payload = $notif->toArray($techUser);
            if (!empty($payload['title']) && !empty($payload['message'])) {
                NotificationService::sendToUser(
                    $techUser,
                    (string) $payload['title'],
                    (string) $payload['message'],
                    'tax_remittance',
                    alsoWeb: false
                );
            }
        }

        return back()->with('success', 'Setoran PPN ditolak. Teknisi telah diberitahu untuk mengunggah bukti transfer ulang.');
    }
}
