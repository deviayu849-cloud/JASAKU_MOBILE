<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\Api\PaymentResource;
use App\Models\Payment;
use App\Models\Technician;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Models\Notification;
use App\Models\User;
use App\Services\FirebaseNotificationService;
use App\Services\NotificationService;
use Illuminate\Support\Facades\Log;


class PaymentController extends Controller
{
    /**
     * Approve a pending payment (Admin or assigned technician).
     */
    
public function approve(Request $request, Payment $payment): JsonResponse
{
    $user = $request->user();

    $payment->loadMissing('invoice.booking');

    if ($user->role !== 'admin') {
        $technician = Technician::where('user_id', $user->id)->first()
            ?? Technician::where('email', $user->email)->first();

        if (
            !$technician ||
            $payment->invoice->booking->technician_id !== $technician->id
        ) {
            return response()->json([
                'message' => 'Hanya admin atau teknisi terkait yang dapat menyetujui pembayaran.',
            ], 403);
        }
    }

    $validated = $request->validate([
        'notes' => 'nullable|string|max:500',
    ]);

    DB::transaction(function () use ($payment, $user, $validated) {
        $payment->update([
            'status' => 'approved',
            'approved_by' => $user->id,
            'approved_date' => now(),
            'notes' => $validated['notes'] ?? $payment->notes ?? 'Approved',
        ]);

        $invoice = $payment->invoice;
        $approvedSum = $invoice->payments()
            ->where('status', 'approved')
            ->sum('amount');

        if ($approvedSum >= $invoice->total) {
            $invoice->update([
                'status' => 'paid',
                'paid_date' => now(),
            ]);
        }
    });

    // Ambil data Customer.
    $payment->load('invoice.booking.customer');

    $customer = $payment->invoice->booking->customer ?? null;

    $customerUser = $customer
        ? User::where('email', $customer->email)->first()
        : null;

    if ($customerUser) {
        $title = 'Pembayaran Diterima';
        $message = 'Pembayaran Anda telah disetujui.';
        NotificationService::sendToUser($customerUser, $title, $message, 'payment');
    } else {
        Log::warning('CUSTOMER USER TIDAK DITEMUKAN', [
            'payment_id' => $payment->id,
        ]);
    }

// ==========================================
// NOTIFIKASI KE TEKNISI KETIKA ADMIN
// MENGKONFIRMASI PEMBAYARAN
// ==========================================

// Notifikasi hanya dikirim jika yang menyetujui adalah admin.
if ($user->role === 'admin') {

    // Ambil data booking.
    $booking = $payment->invoice->booking;

    // Cari teknisi berdasarkan technician_id.
    $technician = $booking
        ? Technician::find($booking->technician_id)
        : null;

    // Cari akun User milik teknisi.
    $technicianUser = $technician && $technician->user_id
        ? User::find($technician->user_id)
        : null;

    if ($technicianUser) {

        $title = 'Pembayaran Dikonfirmasi';

        $message = 'Pembayaran customer telah dikonfirmasi oleh admin. Silakan periksa detail pembayaran.';

        // 1. Simpan notifikasi ke database.
        Notification::create([
            'user_id' => $technicianUser->id,
            'title' => $title,
            'message' => $message,
            'type' => 'payment',
            'is_read' => false,
        ]);

        // 2. Kirim push notification Firebase.
        if (!empty($technicianUser->fcm_token)) {

            try {

                $result = app(FirebaseNotificationService::class)
                    ->sendToToken(
                        $technicianUser->fcm_token,
                        $title,
                        $message
                    );

                Log::info('FCM PEMBAYARAN TEKNISI BERHASIL', [
                    'user_id' => $technicianUser->id,
                    'payment_id' => $payment->id,
                    'response' => $result,
                ]);

            } catch (\Throwable $e) {

                Log::error('FCM PEMBAYARAN TEKNISI GAGAL', [
                    'user_id' => $technicianUser->id,
                    'payment_id' => $payment->id,
                    'error' => $e->getMessage(),
                ]);
            }

        } else {

            Log::warning('FCM TOKEN TEKNISI KOSONG', [
                'user_id' => $technicianUser->id,
            ]);
        }

    } else {

        Log::warning('AKUN TEKNISI TIDAK DITEMUKAN UNTUK NOTIFIKASI PEMBAYARAN', [
            'payment_id' => $payment->id,
        ]);
    }
}

    return response()->json([
        'message' => 'Pembayaran disetujui.',
        'payment' => new PaymentResource($payment->fresh()),
    ], 200);
}


public function reject(Request $request, Payment $payment): JsonResponse
{
    $user = $request->user();

    $payment->loadMissing('invoice.booking');

    if ($user->role !== 'admin') {

        $technician = Technician::where(
            'user_id',
            $user->id
        )->first()
        ?? Technician::where(
            'email',
            $user->email
        )->first();

        if (
            !$technician ||
            $payment->invoice->booking->technician_id !== $technician->id
        ) {
            return response()->json([
                'message' => 'Hanya admin atau teknisi terkait yang dapat menolak pembayaran.',
            ], 403);
        }
    }

    $validated = $request->validate([
        'reason' => 'required|string|max:500',
    ]);

    $payment->update([
        'status' => 'rejected',
        'approved_by' => $user->id,
        'approved_date' => now(),
        'notes' => $validated['reason'],
    ]);

    $payment->load('invoice.booking.customer');

    $customerUser = User::where(
        'email',
        $payment->invoice->booking->customer->email
    )->first();

    if ($customerUser) {

        Notification::create([
            'user_id' => $customerUser->id,
            'title' => 'Pembayaran Ditolak',
            'message' => $validated['reason'],
            'type' => 'payment',
        ]);

    }

    return response()->json([
        'message' => 'Pembayaran ditolak.',
        'payment' => new PaymentResource(
            $payment->fresh()
        ),
    ], 200);
}
}