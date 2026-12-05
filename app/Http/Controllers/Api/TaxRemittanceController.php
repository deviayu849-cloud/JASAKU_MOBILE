<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TaxRemittance;
use App\Models\Technician;
use App\Models\User;
use App\Notifications\TaxRemittanceNotification;
use App\Services\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class TaxRemittanceController extends Controller
{
    private function currentTechnician(User $user): ?Technician
    {
        return Technician::where('user_id', $user->id)->first()
            ?? Technician::where('email', $user->email)->first();
    }

    /**
     * List setoran PPN untuk teknisi yang login.
     */
    public function technicianIndex(Request $request): JsonResponse
    {
        $user = $request->user();
        if ($user->role !== 'technician') {
            return response()->json(['message' => 'Akses khusus teknisi.'], 403);
        }

        $technician = $this->currentTechnician($user);
        if (!$technician) {
            return response()->json(['message' => 'Data teknisi tidak ditemukan.'], 404);
        }

        $remittances = TaxRemittance::where('technician_id', $technician->id)
            ->with(['invoice', 'booking.service', 'booking.customer'])
            ->latest('id')
            ->get();

        $all = TaxRemittance::where('technician_id', $technician->id);

        return response()->json([
            'remittances' => $remittances,
            'stats' => [
                'unpaid_count' => (clone $all)->whereIn('status', ['unpaid', 'rejected'])->count(),
                'unpaid_total' => (float) (clone $all)->whereIn('status', ['unpaid', 'rejected'])->sum('tax_amount'),
                'pending_count' => (clone $all)->where('status', 'pending_verification')->count(),
                'pending_total' => (float) (clone $all)->where('status', 'pending_verification')->sum('tax_amount'),
                'verified_count' => (clone $all)->where('status', 'verified')->count(),
                'verified_total' => (float) (clone $all)->where('status', 'verified')->sum('tax_amount'),
            ],
            'admin_channel' => TaxRemittance::adminChannel(),
            'admin_account' => TaxRemittance::adminAccount(),
            'admin_account_name' => TaxRemittance::ADMIN_ACCOUNT_NAME,
        ], 200);
    }

    /**
     * Teknisi mengirim bukti transfer setoran PPN ke DANA Admin.
     */
    public function technicianSubmit(Request $request, TaxRemittance $remittance): JsonResponse
    {
        $user = $request->user();
        if ($user->role !== 'technician') {
            return response()->json(['message' => 'Akses khusus teknisi.'], 403);
        }

        $technician = $this->currentTechnician($user);
        if (!$technician || (int) $remittance->technician_id !== (int) $technician->id) {
            return response()->json(['message' => 'Anda tidak memiliki akses ke setoran PPN ini.'], 403);
        }

        if ($remittance->status === 'verified') {
            return response()->json(['message' => 'Setoran PPN ini sudah terverifikasi lunas.'], 422);
        }

        if ($remittance->status === 'pending_verification') {
            return response()->json(['message' => 'Bukti setoran PPN sedang menunggu verifikasi admin.'], 422);
        }

        $validated = $request->validate([
            'transfer_reference' => 'nullable|string|max:100',
            'transfer_proof' => 'required|file|mimes:jpg,jpeg,png,pdf|max:10240',
            'notes' => 'nullable|string|max:500',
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

        $notification = new TaxRemittanceNotification($remittance, 'submitted');
        User::where('role', 'admin')->each(function (User $admin) use ($notification) {
            $admin->notify($notification);
            NotificationService::sendToUser($admin, 'Setoran PPN Baru', 'Teknisi mengirim bukti transfer PPN.', 'tax_remittance', alsoWeb: false);
        });

        return response()->json([
            'message' => 'Bukti transfer PPN berhasil dikirim! Menunggu verifikasi admin.',
            'remittance' => $remittance->fresh(['invoice', 'booking.service', 'booking.customer']),
        ], 200);
    }

    /**
     * List seluruh setoran PPN untuk admin.
     */
    public function adminIndex(Request $request): JsonResponse
    {
        if ($request->user()->role !== 'admin') {
            return response()->json(['message' => 'Akses khusus admin.'], 403);
        }

        $query = TaxRemittance::with(['technician', 'invoice', 'booking.service', 'booking.customer'])
            ->latest('id');

        $status = $request->query('status');
        if ($status && in_array($status, ['unpaid', 'pending_verification', 'verified', 'rejected'], true)) {
            $query->where('status', $status);
        }

        return response()->json([
            'remittances' => $query->get(),
            'stats' => [
                'pending_count' => TaxRemittance::where('status', 'pending_verification')->count(),
                'pending_total' => (float) TaxRemittance::where('status', 'pending_verification')->sum('tax_amount'),
                'unpaid_count' => TaxRemittance::whereIn('status', ['unpaid', 'rejected'])->count(),
                'unpaid_total' => (float) TaxRemittance::whereIn('status', ['unpaid', 'rejected'])->sum('tax_amount'),
                'verified_count' => TaxRemittance::where('status', 'verified')->count(),
                'verified_total' => (float) TaxRemittance::where('status', 'verified')->sum('tax_amount'),
            ],
            'admin_channel' => TaxRemittance::adminChannel(),
            'admin_account' => TaxRemittance::adminAccount(),
            'admin_account_name' => TaxRemittance::ADMIN_ACCOUNT_NAME,
        ], 200);
    }

    /**
     * Admin menyetujui setoran PPN.
     */
    public function adminVerify(Request $request, TaxRemittance $remittance): JsonResponse
    {
        if ($request->user()->role !== 'admin') {
            return response()->json(['message' => 'Akses khusus admin.'], 403);
        }

        if ($remittance->status !== 'pending_verification') {
            return response()->json(['message' => 'Hanya setoran berstatus Menunggu Verifikasi yang dapat disetujui.'], 422);
        }

        $remittance->update([
            'status' => 'verified',
            'verified_by' => $request->user()->id,
            'verified_at' => now(),
            'rejection_reason' => null,
        ]);

        $techUser = $remittance->technician?->user
            ?? User::where('email', $remittance->technician?->email)->first();

        if ($techUser) {
            $techUser->notify(new TaxRemittanceNotification($remittance, 'verified'));
            NotificationService::sendToUser($techUser, 'Setoran PPN Diverifikasi', 'Setoran PPN Anda telah disetujui admin.', 'tax_remittance', alsoWeb: false);
        }

        return response()->json([
            'message' => 'Setoran PPN berhasil diverifikasi.',
            'remittance' => $remittance->fresh(['technician', 'invoice', 'booking.service', 'booking.customer']),
        ], 200);
    }

    /**
     * Admin menolak setoran PPN dengan alasan.
     */
    public function adminReject(Request $request, TaxRemittance $remittance): JsonResponse
    {
        if ($request->user()->role !== 'admin') {
            return response()->json(['message' => 'Akses khusus admin.'], 403);
        }

        if ($remittance->status !== 'pending_verification') {
            return response()->json(['message' => 'Hanya setoran berstatus Menunggu Verifikasi yang dapat ditolak.'], 422);
        }

        $validated = $request->validate([
            'rejection_reason' => 'required|string|max:500',
        ]);

        $remittance->update([
            'status' => 'rejected',
            'verified_by' => $request->user()->id,
            'verified_at' => now(),
            'rejection_reason' => $validated['rejection_reason'],
        ]);

        $techUser = $remittance->technician?->user
            ?? User::where('email', $remittance->technician?->email)->first();

        if ($techUser) {
            $techUser->notify(new TaxRemittanceNotification($remittance, 'rejected'));
            NotificationService::sendToUser($techUser, 'Setoran PPN Ditolak', 'Alasan: ' . $validated['rejection_reason'], 'tax_remittance', alsoWeb: false);
        }

        return response()->json([
            'message' => 'Setoran PPN ditolak. Teknisi telah diberitahu.',
            'remittance' => $remittance->fresh(['technician', 'invoice', 'booking.service', 'booking.customer']),
        ], 200);
    }
}
