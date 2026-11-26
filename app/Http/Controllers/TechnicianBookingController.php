<?php

namespace App\Http\Controllers;

use App\Models\Booking;
use App\Models\Technician;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use App\Models\Notification;
use App\Models\User;
use App\Services\NotificationService;


/**
 * TechnicianBookingController
 * 
 * Controller untuk mengelola booking dari perspektif technician.
 * Technician hanya bisa melihat dan mengelola booking yang ditugaskan ke mereka.
 */
class TechnicianBookingController extends Controller
{
    /**
     * Tampilkan daftar pesanan masuk (bookings assigned to this technician)
     */
    public function index()
    {
        $user = Auth::user();
        $technician = Technician::where('user_id', $user->id)->first();

        if (!$technician) {
            abort(404, 'Data teknisi tidak ditemukan');
        }

        // Get all bookings assigned to this technician
        $bookings = Booking::where('technician_id', $technician->id)
            ->with('service', 'customer', 'invoice')
            ->orderBy('scheduled_date', 'desc')
            ->paginate(10);

        return view('technician.bookings.index', compact('bookings', 'technician'));
    }

    /**
     * Tampilkan detail pesanan
     */
    public function show(Booking $booking)
    {
        $user = Auth::user();
        $technician = Technician::where('user_id', $user->id)->first();

        if (!$technician) {
            abort(404, 'Data teknisi tidak ditemukan');
        }

        // Cek apakah booking ini milik technician ini
        if ($booking->technician_id !== $technician->id) {
            abort(403, 'Anda tidak memiliki akses ke pesanan ini');
        }

        $booking->load('service', 'customer', 'invoice', 'rating');

        return view('technician.bookings.show', compact('booking', 'technician'));
    }

    /**
     * Mark booking as completed
     */
    public function markAsCompleted(Booking $booking)
    {
        $user = Auth::user();
        $technician = Technician::where('user_id', $user->id)->first();

        if (!$technician) {
            abort(404, 'Data teknisi tidak ditemukan');
        }

        // Cek apakah booking ini milik technician ini
        if ($booking->technician_id !== $technician->id) {
            abort(403, 'Anda tidak memiliki akses ke pesanan ini');
        }

        // Update booking status ke completed
        $booking->update(['status' => 'completed']);

        // Kirim notifikasi ke customer bahwa servis selesai
        $customerUser = User::where(
            'email',
            $booking->customer->email
        )->first();

        if ($customerUser) {
            NotificationService::sendToUser(
                $customerUser,
                'Servis Selesai',
                'Servis Anda #' . $booking->id . ' telah selesai dikerjakan oleh teknisi. Silakan berikan ulasan dan rating!',
                'booking'
            );
        }

        return redirect()
            ->route('technician.bookings.show', $booking)
            ->with('success', 'Pesanan berhasil ditandai selesai');
    }

    /**
     * Accept a booking (change status from pending to confirmed)
     */
    public function accept(Booking $booking)
{
    $user = Auth::user();
    $technician = Technician::where('user_id', $user->id)->first();

    if (!$technician) {
        abort(404, 'Data teknisi tidak ditemukan');
    }

    if ($booking->technician_id !== $technician->id) {
        abort(403, 'Anda tidak memiliki akses ke pesanan ini');
    }

    $booking->update([
        'status' => 'confirmed'
    ]);

    // Kirim notifikasi ke customer
    $customerUser = User::where(
        'email',
        $booking->customer->email
    )->first();

    if ($customerUser) {
        NotificationService::sendToUser(
            $customerUser,
            'Pemesanan Diterima',
            'Kabar baik! Teknisi telah menerima pesanan servis kamu.',
            'booking'
        );
    }

    return redirect()
        ->route('technician.bookings.show', $booking)
        ->with('success', 'Pesanan berhasil diterima');
}

    /**
     * Reject a booking
     */
    public function reject(Booking $booking, Request $request)
{
    $user = Auth::user();
    $technician = Technician::where('user_id', $user->id)->first();

    if (!$technician) {
        abort(404, 'Data teknisi tidak ditemukan');
    }

    // Cek apakah booking ini milik technician ini
    if ($booking->technician_id !== $technician->id) {
        abort(403, 'Anda tidak memiliki akses ke pesanan ini');
    }

    $request->validate([
        'reason' => 'required|string|min:10',
    ]);

    // Update status booking
    $booking->update([
        'status' => 'cancelled',
        'cancellation_reason' => $request->reason,
    ]);

    // Ambil user customer
    $customerUser = User::where(
        'email',
        $booking->customer->email
    )->first();

    // Buat notifikasi
    if ($customerUser) {
        NotificationService::sendToUser(
            $customerUser,
            'Pemesanan Ditolak',
            'Mohon maaf, teknisi tidak dapat menerima pesanan servis kamu. Alasan: ' . $request->reason,
            'booking'
        );
    }

    return redirect()
        ->route('technician.bookings.index')
        ->with('success', 'Pesanan berhasil ditolak');
}
}