<?php

namespace App\Http\Controllers;

use App\Models\Rating;
use App\Models\Booking;
use App\Models\Technician;
use App\Models\User;
use App\Services\NotificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class RatingController extends Controller
{
    /**
     * Display ratings untuk satu booking (GET /bookings/{id}/ratings)
     */
    public function showForBooking(Booking $booking)
    {
        $customer = \App\Models\Customer::where('email', Auth::user()->email)->first();
        abort_unless($customer && $customer->id === $booking->customer_id, 403);

        $rating = Rating::where('booking_id', $booking->id)->first();
        return response()->json(['rating' => $rating]);
    }

    /**
     * Create/Store rating untuk booking yang sudah completed
     * POST /bookings/{id}/ratings
     */
    public function store(Request $request, Booking $booking)
    {
        // Resolve customer record via email matching (users.id != customers.id)
        $customer = \App\Models\Customer::where('email', Auth::user()->email)->first();
        if (!$customer) {
            abort(404, 'Data pelanggan tidak ditemukan');
        }

        // Validasi: hanya customer dari booking yang bisa beri rating
        if ($customer->id !== $booking->customer_id) {
            abort(403, 'Anda tidak memiliki akses ke pemesanan ini');
        }

        // Validasi: booking harus sudah completed
        if ($booking->status !== 'completed') {
            return back()->with('error', 'Rating hanya bisa diberikan setelah layanan selesai.');
        }

        if (!$booking->technician_id) {
            return back()->with('error', 'Pemesanan ini belum memiliki teknisi untuk diberi rating.');
        }

        // Validasi input
        $validated = $request->validate([
            'rating' => 'required|integer|min:1|max:5',
            'review' => 'nullable|string|max:1000',
        ]);

        // Cek apakah sudah ada rating untuk booking ini
        $existingRating = Rating::where('booking_id', $booking->id)->first();
        if ($existingRating) {
            return back()->with('error', 'Anda sudah memberikan rating untuk layanan ini.');
        }

        // Create rating
        $rating = Rating::create([
            'booking_id' => $booking->id,
            'customer_id' => $customer->id,
            'technician_id' => $booking->technician_id,
            'rating' => $validated['rating'],
            'review' => $validated['review'] ?? null,
        ]);

        // Kirim notifikasi Web + Mobile In-App + Push FCM ke Teknisi & Customer
        $booking->loadMissing(['technician.user', 'service']);
        $tech = $booking->technician;
        $techUser = $tech?->user ?? ($tech?->email ? User::where('email', $tech->email)->first() : null);
        $stars = (int) $validated['rating'];
        $reviewText = trim((string) ($validated['review'] ?? ''));

        if ($techUser) {
            $techMsg = "{$customer->name} memberikan rating {$stars}/5 bintang untuk layanan " . ($booking->service?->name ?? 'Servis') . '.';
            if ($reviewText !== '') {
                $techMsg .= " Ulasan: {$reviewText}";
            }
            NotificationService::sendToUser(
                $techUser,
                'Kamu Mendapatkan Rating Baru',
                $techMsg,
                'rating',
                route('technician.ratings.index')
            );
        }

        NotificationService::sendToUser(
            Auth::user(),
            'Rating Berhasil Dikirim',
            'Terima kasih! Rating dan ulasan Anda telah tersimpan.',
            'rating',
            route('customer.bookings.show', $booking)
        );

        return redirect()
            ->route('customer.bookings.show', $booking)
            ->with('success', 'Terima kasih! Rating Anda sudah tersimpan dan diperhitungkan pada rating teknisi.');
    }

    /**
     * Update rating
     * PUT /ratings/{id}
     */
    public function update(Request $request, Rating $rating)
    {
        // Resolve customer record via email matching
        $customer = \App\Models\Customer::where('email', Auth::user()->email)->first();

        // Validasi: hanya pemberi rating yang bisa edit
        if (!$customer || $customer->id !== $rating->customer_id) {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $validated = $request->validate([
            'rating' => 'required|integer|min:1|max:5',
            'review' => 'nullable|string|max:1000',
        ]);

        $rating->update($validated);

        return response()->json([
            'message' => 'Rating berhasil diubah',
            'rating' => $rating
        ]);
    }

    /**
     * Delete rating
     * DELETE /ratings/{id}
     */
    public function destroy(Rating $rating)
    {
        // Resolve customer record via email matching
        $customer = \App\Models\Customer::where('email', Auth::user()->email)->first();

        // Validasi: hanya pemberi rating yang bisa delete
        if (!$customer || $customer->id !== $rating->customer_id) {
            return response()->json(['error' => 'Unauthorized'], 403);
        }

        $rating->delete();

        return response()->json(['message' => 'Rating berhasil dihapus']);
    }

    /**
     * Get ratings untuk satu technician
     * GET /technicians/{id}/ratings
     */
    public function getTechnicianRatings(Technician $technician)
    {
        $ratings = Rating::where('technician_id', $technician->id)
            ->with(['customer', 'booking'])
            ->latest()
            ->paginate(10);

        $averageRating = Rating::averageForTechnician($technician->id);
        $totalRatings = Rating::countForTechnician($technician->id);

        return response()->json([
            'technician' => $technician,
            'ratings' => $ratings,
            'statistics' => [
                'average_rating' => round($averageRating, 2),
                'total_ratings' => $totalRatings,
            ]
        ]);
    }

    /**
     * Get top rated technicians
     * GET /technicians/top-rated
     */
    public function getTopRatedTechnicians()
    {
        $topTechnicians = Technician::query()
            ->where('status', '!=', 'inactive')
            ->withAvg('ratings as avg_rating', 'rating')
            ->withCount('ratings as total_ratings')
            ->orderByDesc('avg_rating')
            ->limit(10)
            ->get();

        return response()->json(['technicians' => $topTechnicians]);
    }
}
