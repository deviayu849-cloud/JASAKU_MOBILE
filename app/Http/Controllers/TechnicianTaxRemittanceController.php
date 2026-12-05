<?php

namespace App\Http\Controllers;

use App\Models\TaxRemittance;
use App\Models\Technician;
use App\Models\User;
use App\Notifications\TaxRemittanceNotification;
use App\Services\NotificationService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Storage;
use Illuminate\View\View;

class TechnicianTaxRemittanceController extends Controller
{
    private function currentTechnician(): Technician
    {
        $user = Auth::user();
        $technician = Technician::where('user_id', $user->id)->first()
            ?? Technician::where('email', $user->email)->first();

        if (!$technician) {
            abort(404, 'Data teknisi tidak ditemukan.');
        }

        return $technician;
    }

    public function index(): View
    {
        $technician = $this->currentTechnician();

        $remittances = TaxRemittance::where('technician_id', $technician->id)
            ->with(['invoice', 'booking.service', 'booking.customer', 'payment'])
            ->latest('id')
            ->paginate(10);

        $allForTech = TaxRemittance::where('technician_id', $technician->id);

        $stats = [
            'unpaid_count' => (clone $allForTech)->whereIn('status', ['unpaid', 'rejected'])->count(),
            'unpaid_total' => (float) (clone $allForTech)->whereIn('status', ['unpaid', 'rejected'])->sum('tax_amount'),
            'pending_count' => (clone $allForTech)->where('status', 'pending_verification')->count(),
            'pending_total' => (float) (clone $allForTech)->where('status', 'pending_verification')->sum('tax_amount'),
            'verified_count' => (clone $allForTech)->where('status', 'verified')->count(),
            'verified_total' => (float) (clone $allForTech)->where('status', 'verified')->sum('tax_amount'),
        ];

        $adminChannel = TaxRemittance::adminChannel();
        $adminAccount = TaxRemittance::adminAccount();
        $adminAccountName = TaxRemittance::ADMIN_ACCOUNT_NAME;

        return view('technician.tax-remittances.index', compact(
            'remittances',
            'stats',
            'adminChannel',
            'adminAccount',
            'adminAccountName'
        ));
    }

    public function submit(Request $request, TaxRemittance $remittance): RedirectResponse
    {
        $technician = $this->currentTechnician();

        if ((int) $remittance->technician_id !== (int) $technician->id) {
            abort(403, 'Anda tidak memiliki akses ke setoran PPN ini.');
        }

        if ($remittance->status === 'verified') {
            return back()->with('info', 'Setoran PPN ini sudah terverifikasi lunas.');
        }

        if ($remittance->status === 'pending_verification') {
            return back()->with('info', 'Bukti setoran PPN ini sudah dikirim dan sedang menunggu verifikasi admin.');
        }

        $validated = $request->validate([
            'transfer_reference' => 'nullable|string|max:100',
            'transfer_proof' => 'required|file|mimes:jpg,jpeg,png,pdf|max:10240',
            'notes' => 'nullable|string|max:500',
        ], [
            'transfer_proof.required' => 'Mohon unggah bukti transfer PPN ke DANA Admin.',
            'transfer_proof.mimes' => 'Format file bukti transfer harus JPG, PNG, atau PDF.',
            'transfer_proof.max' => 'Ukuran file bukti transfer maksimal 10MB.',
        ]);

        if ($remittance->transfer_proof && Storage::disk('public')->exists($remittance->transfer_proof)) {
            Storage::disk('public')->delete($remittance->transfer_proof);
        }

        $file = $request->file('transfer_proof');
        $filename = 'ppn-' . $remittance->id . '-' . now()->timestamp . '.' . $file->getClientOriginalExtension();
        $proofPath = $file->storeAs('tax_remittances', $filename, 'public');

        $remittance->update([
            'destination_channel' => TaxRemittance::adminChannel(),
            'destination_account' => TaxRemittance::adminAccount(),
            'transfer_reference' => $validated['transfer_reference'] ?? null,
            'transfer_proof' => $proofPath,
            'notes' => $validated['notes'] ?? null,
            'status' => 'pending_verification',
            'submitted_at' => now(),
            'rejection_reason' => null,
        ]);

        // Notify all admins (Web + Mobile In-App + FCM Push)
        $notification = new TaxRemittanceNotification($remittance, 'submitted');
        User::where('role', 'admin')->each(function (User $admin) use ($notification) {
            $admin->notify($notification);
            $payload = $notification->toArray($admin);
            if (!empty($payload['title']) && !empty($payload['message'])) {
                NotificationService::sendToUser(
                    $admin,
                    (string) $payload['title'],
                    (string) $payload['message'],
                    'tax_remittance',
                    alsoWeb: false
                );
            }
        });

        return redirect()
            ->route('technician.tax-remittances.index')
            ->with('success', '✓ Bukti transfer PPN ke DANA Admin (' . TaxRemittance::adminAccount() . ') berhasil dikirim! Menunggu verifikasi admin.');
    }
}
