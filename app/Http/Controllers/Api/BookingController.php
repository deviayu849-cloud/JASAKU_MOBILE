<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\Api\BookingResource;
use App\Models\Booking;
use App\Models\Customer;
use App\Models\Invoice;
use App\Models\Notification;
use App\Models\Rating;
use App\Models\Service;
use App\Models\Technician;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use App\Services\FirebaseNotificationService;
use App\Services\NotificationService;


class BookingController extends Controller
{
    /**
     * Get list of bookings based on user role.
     */
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        $query = Booking::with([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        if ($user->role === 'customer') {
            $customer = Customer::where('email', $user->email)->first();

            if (!$customer) {
                return response()->json([
                    'bookings' => [],
                ], 200);
            }

            $query->where('customer_id', $customer->id);
        } elseif ($user->role === 'technician') {
            $technician = Technician::where('user_id', $user->id)->first()
                ?? Technician::where('email', $user->email)->first();

            if (!$technician) {
                return response()->json([
                    'bookings' => [],
                ], 200);
            }

            $query->where('technician_id', $technician->id);
        }

        $bookings = $query
            ->orderBy('scheduled_date', 'desc')
            ->get();

        return response()->json([
            'bookings' => BookingResource::collection($bookings),
        ], 200);
    }

    /**
     * Create a new booking.
     */
    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        $minTime = Carbon::now()->addMinutes(30);
        $validated = $request->validate([
            'service_id' => 'required|exists:services,id',
            'technician_id' => 'nullable|exists:technicians,id',
            'scheduled_date' => 'required|date|after:' . $minTime->toIso8601String(),
            'service_location' => 'required|string|max:500',
            'notes' => 'nullable|string|max:1000',
        ], [
            'scheduled_date.after' => 'Jadwal servis minimal 30 menit dari waktu pemesanan saat ini.',
        ]);

        $customer = Customer::firstOrCreate(
            ['email' => $user->email],
            [
                'name' => $user->name,
                'phone' => '',
                'address' => $validated['service_location'],
            ]
        );

        $targetDate = Carbon::parse($validated['scheduled_date']);
        $assignedTechId = $validated['technician_id'] ?? null;

        // Cek ketersediaan teknisi yang dipilih secara spesifik
        if ($assignedTechId) {
            $chosenTech = Technician::find($assignedTechId);
            if ($chosenTech && $chosenTech->status === 'inactive') {
                return response()->json([
                    'message' => 'Teknisi ' . $chosenTech->name . ' sedang libur / tidak dapat bertugas hari ini. Silakan pilih teknisi lain.',
                    'errors' => [
                        'technician_id' => ['Teknisi ' . $chosenTech->name . ' sedang libur.'],
                    ],
                ], 422);
            }

            // Cek bentrok jadwal servis dalam rentang 90 menit (sebelum / sesudah)
            $rangeStart = $targetDate->copy()->subMinutes(90);
            $rangeEnd = $targetDate->copy()->addMinutes(90);

            $conflict = Booking::where('technician_id', $assignedTechId)
                ->whereIn('status', ['pending', 'confirmed', 'in_progress'])
                ->whereBetween('scheduled_date', [$rangeStart, $rangeEnd])
                ->first();

            if ($conflict) {
                $conflictTime = Carbon::parse($conflict->scheduled_date)->format('H:i');
                return response()->json([
                    'message' => 'Teknisi ' . $chosenTech->name . ' sudah memiliki jadwal servis pada jam ' . $conflictTime . ' WIB. Silakan pilih jam lain atau teknisi lain.',
                    'errors' => [
                        'technician_id' => ['Teknisi sudah ada jadwal servis di jam ' . $conflictTime . ' WIB.'],
                    ],
                ], 422);
            }
        } else {
            // Jika pilih otomatis, cari teknisi yang available dan tidak bentrok
            $rangeStart = $targetDate->copy()->subMinutes(90);
            $rangeEnd = $targetDate->copy()->addMinutes(90);

            $availableTech = Technician::where('status', 'available')
                ->whereDoesntHave('bookings', function ($q) use ($rangeStart, $rangeEnd) {
                    $q->whereIn('status', ['pending', 'confirmed', 'in_progress'])
                      ->whereBetween('scheduled_date', [$rangeStart, $rangeEnd]);
                })
                ->first();

            if ($availableTech) {
                $assignedTechId = $availableTech->id;
            }
        }

        $service = Service::findOrFail($validated['service_id']);

        $booking = DB::transaction(function () use (
            $customer,
            $service,
            $validated,
            $assignedTechId
        ) {
            $booking = Booking::create([
                'customer_id' => $customer->id,
                'service_id' => $service->id,
                'technician_id' => $assignedTechId,
                'scheduled_date' => Carbon::parse(
                    $validated['scheduled_date']
                ),
                'service_location' => $validated['service_location'],
                'notes' => $validated['notes'] ?? null,
                'status' => 'pending',
                'total_price' => $service->price,
            ]);

            // Generate invoice automatically.
            $subtotal = (float) $service->price;
            $tax = round($subtotal * 0.1, 2);
            $total = $subtotal + $tax;

            Invoice::create([
                'booking_id' => $booking->id,
                'invoice_number' => 'INV-'
                    . now()->format('Ymd')
                    . '-'
                    . sprintf('%04d', $booking->id),
                'subtotal' => $subtotal,
                'tax' => $tax,
                'total' => $total,
                'status' => 'issued',
                'due_date' => Carbon::parse(
                    $validated['scheduled_date']
                )->addDays(3),
            ]);

            return $booking;
        });

        $booking->load([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        // Notify customer (In-App + FCM Push via NotificationService — single clean delivery)
        NotificationService::sendToUser(
            $user,
            'Booking Berhasil',
            "Booking layanan {$service->name} (#{$booking->id}) berhasil dibuat.",
            'booking'
        );

        // Notify admins (In-App + FCM Push)
        $adminCustomerName = $customer->name ?? $user->name ?? 'Pelanggan';
        User::where('role', 'admin')->each(function (User $admin) use ($adminCustomerName, $service, $booking) {
            NotificationService::sendToUser(
                $admin,
                "Booking Baru #{$booking->id}",
                "{$adminCustomerName} memesan layanan {$service->name}.",
                'booking'
            );
        });

        // Notify the assigned technician, if any.
        if ($booking->technician_id) {
            $technician = Technician::find($booking->technician_id);

            if ($technician && $technician->user_id) {
                $customerName = $customer->name ?? $user->name ?? 'Pelanggan';
                $serviceName = $service->name ?? 'Servis';
                $scheduledTime = Carbon::parse($booking->scheduled_date)->translatedFormat('d M Y, H:i');

                $techTitle = 'Booking Servis Baru';
                $techMessage = "Booking baru atas nama {$customerName} untuk layanan {$serviceName} pada {$scheduledTime} WIB (#{$booking->id}).";

                Notification::create([
                    'user_id' => $technician->user_id,
                    'title' => $techTitle,
                    'message' => $techMessage,
                    'type' => 'booking',
                    'is_read' => false,
                ]);

                // Kirim push notification ke teknisi.
                $technicianUser = User::find($technician->user_id);

                $this->sendPushNotification(
                    $technicianUser,
                    $techTitle,
                    $techMessage
                );
            }
        }

        return response()->json([
            'booking' => new BookingResource($booking),
        ], 201);
    }

    /**
     * Update booking status and notify the customer.
     */
    public function updateStatus(
        Request $request,
        Booking $booking
    ): JsonResponse {
        $user = $request->user();

        $booking->loadMissing([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        // Use only statuses supported by the database enum.
        $validated = $request->validate([
            'status' => 'required|string|in:pending,confirmed,en_route,in_progress,completed,cancelled',
            'notes' => 'nullable|string|max:1000',
        ]);

        $previousStatus = $booking->status;
        $newStatus = $validated['status'];

        // Check customer permissions.
        if ($user->role === 'customer') {
            $customer = Customer::where(
                'email',
                $user->email
            )->first();

            if (
                !$customer
                || $booking->customer_id !== $customer->id
            ) {
                return response()->json([
                    'message' => 'Anda tidak memiliki akses ke booking ini.',
                ], 403);
            }

            if ($newStatus !== 'cancelled') {
                return response()->json([
                    'message' => 'Customer hanya dapat membatalkan booking.',
                ], 403);
            }

            if (!in_array($previousStatus, ['pending', 'confirmed'], true)) {
                return response()->json([
                    'message' => 'Booking ini tidak dapat dibatalkan pada status saat ini.',
                ], 422);
            }
        // Check technician permissions.
        } elseif ($user->role === 'technician') {
            $technician = Technician::where(
                'user_id',
                $user->id
            )->first()
                ?? Technician::where(
                    'email',
                    $user->email
                )->first();

            if (
                !$technician
                || $booking->technician_id !== $technician->id
            ) {
                return response()->json([
                    'message' => 'Anda tidak ditugaskan pada booking ini.',
                ], 403);
            }

            

            // Do not allow technicians to set a booking back to pending.
            if ($newStatus === 'pending') {
                return response()->json([
                    'message' => 'Status booking tidak dapat dikembalikan menjadi pending.',
                ], 422);
            }
        } else {
            return response()->json([
                'message' => 'Role pengguna tidak diizinkan mengubah status booking.',
            ], 403);
        }

        // Determine whether this is a technician rejection.
        $isTechnicianRejecting = (
            $user->role === 'technician'
            && $previousStatus === 'pending'
            && $newStatus === 'cancelled'
        );

        // Auto‑transition for technician actions:
// - When a technician clicks "Mulai" (sends status 'confirmed' while already 'confirmed'),
//   change status to 'in_progress' to indicate the job has started.
if ($user->role === 'technician' && $previousStatus === 'confirmed' && $newStatus === 'confirmed') {
    $newStatus = 'in_progress';
}
        

        $updateData = [
            'status' => $newStatus,
        ];

        if ($newStatus === 'completed') {
            $updateData['completion_notes'] =
                $validated['notes']
                ?? $booking->completion_notes
                ?? 'Pekerjaan selesai.';
        } elseif ($newStatus === 'cancelled') {
            if ($isTechnicianRejecting) {
                $updateData['cancellation_reason'] =
                    $validated['notes']
                    ?? 'Pesanan ditolak oleh teknisi.';
            } else {
                $updateData['cancellation_reason'] =
                    $validated['notes']
                    ?? 'Dibatalkan oleh pelanggan.';
            }
        } elseif (!empty($validated['notes'])) {
            $updateData['notes'] = $validated['notes'];
        }

        // Update invoice when applicable.
        if (
            $newStatus === 'completed'
            && $booking->invoice
            && $booking->invoice->status === 'draft'
        ) {
            $booking->invoice->update([
                'status' => 'issued',
            ]);
        }

        // ==========================================
// SIMPAN PERUBAHAN STATUS BOOKING
// ==========================================

$booking->update($updateData);

Log::info('STATUS BOOKING BERHASIL DIPERBARUI', [
    'booking_id' => $booking->id,
    'previous_status' => $previousStatus,
    'new_status' => $newStatus,
    'updated_by' => $user->id,
    'role' => $user->role,
]);


// ==========================================
// NOTIFIKASI KETIKA TEKNISI MENERIMA / MENOLAK
// ==========================================

$isTechnicianResponding = (
    $user->role === 'technician'
    && $previousStatus === 'pending'
    && in_array($newStatus, ['confirmed', 'cancelled'], true)
);

if ($isTechnicianResponding) {

    $customer = $booking->customer;

    $customerUser = $customer && !empty($customer->email)
        ? User::where('email', $customer->email)->first()
        : null;

    if ($customerUser) {

        if ($newStatus === 'confirmed') {
            $title = 'Pemesanan Diterima';
            $message = 'Kabar baik! Teknisi telah menerima pesanan servis kamu.';
        } else {
            $title = 'Pemesanan Ditolak';
            $message = 'Mohon maaf, teknisi tidak dapat menerima pesanan servis kamu.';

            if (!empty($validated['notes'])) {
                $message .= ' Alasan: ' . $validated['notes'];
            }
        }

        Notification::create([
            'user_id' => $customerUser->id,
            'title' => $title,
            'message' => $message,
            'type' => 'booking',
            'is_read' => false,
        ]);

        $this->sendPushNotification(
            $customerUser,
            $title,
            $message
        );

    } else {

        Log::warning(
            'Notifikasi booking tidak dibuat: akun pelanggan tidak ditemukan.',
            [
                'booking_id' => $booking->id,
                'customer_id' => $booking->customer_id,
                'customer_email' => $customer->email ?? null,
            ]
        );
    }
}



// ==========================================
// NOTIFIKASI KETIKA CUSTOMER MEMBATALKAN BOOKING
// ==========================================
if (
    $user->role === 'customer'
    && $previousStatus !== 'cancelled'
    && $newStatus === 'cancelled'
) {

    // ==========================================
    // 1. NOTIFIKASI KE CUSTOMER
    // ==========================================
    $customerTitle = 'Pesanan Berhasil Dibatalkan';

    $customerMessage = 'Pesanan servis kamu berhasil dibatalkan.';

    // Simpan notifikasi ke database customer.
    Notification::create([
        'user_id' => $user->id,
        'title' => $customerTitle,
        'message' => $customerMessage,
        'type' => 'booking',
        'is_read' => false,
    ]);

    // Kirim push notification ke HP customer.
    $this->sendPushNotification(
        $user,
        $customerTitle,
        $customerMessage
    );

    Log::info('NOTIFIKASI PEMBATALAN BOOKING KE CUSTOMER BERHASIL', [
        'booking_id' => $booking->id,
        'customer_user_id' => $user->id,
    ]);


    // ==========================================
    // 2. NOTIFIKASI KE TEKNISI
    // ==========================================
    $booking->loadMissing('technician.user');

    $technicianUser = $booking->technician?->user;

    if ($technicianUser) {

        $technicianTitle = 'Pesanan Dibatalkan Customer';

        $technicianMessage = 'Customer telah membatalkan pesanan servis yang ditugaskan kepada Anda. Silakan periksa detail booking.';

        // Simpan notifikasi ke database teknisi.
        Notification::create([
            'user_id' => $technicianUser->id,
            'title' => $technicianTitle,
            'message' => $technicianMessage,
            'type' => 'booking',
            'is_read' => false,
        ]);

        // Kirim push notification ke HP teknisi.
        $this->sendPushNotification(
            $technicianUser,
            $technicianTitle,
            $technicianMessage
        );

        Log::info('NOTIFIKASI PEMBATALAN BOOKING KE TEKNISI BERHASIL', [
            'booking_id' => $booking->id,
            'technician_user_id' => $technicianUser->id,
        ]);

    } else {

        Log::warning('AKUN TEKNISI TIDAK DITEMUKAN UNTUK NOTIFIKASI PEMBATALAN', [
            'booking_id' => $booking->id,
            'technician_id' => $booking->technician_id,
        ]);
    }
}

// ==========================================
// NOTIFIKASI KETIKA TEKNISI MEMBATALKAN BOOKING
// ==========================================
if (
    $user->role === 'technician'
    && $previousStatus !== 'cancelled'
    && $newStatus === 'cancelled'
) {
    $booking->loadMissing('customer');

    $customer = $booking->customer;

    // Cari akun User milik Customer berdasarkan email.
    $customerUser = $customer && !empty($customer->email)
        ? User::where('email', $customer->email)->first()
        : null;

    if ($customerUser) {

        $cancelTitle = 'Pesanan Dibatalkan Teknisi';

        $cancelMessage = 'Mohon maaf, teknisi telah membatalkan pesanan servis kamu. '
            . 'Silakan buat pesanan baru atau hubungi kami untuk informasi lebih lanjut.';

        if (!empty($validated['notes'])) {
            $cancelMessage .= ' Alasan: ' . $validated['notes'];
        }

        // 1. Simpan notifikasi ke database customer.
        Notification::create([
            'user_id' => $customerUser->id,
            'title' => $cancelTitle,
            'message' => $cancelMessage,
            'type' => 'booking',
            'is_read' => false,
        ]);

        // 2. Kirim push notification ke HP customer.
        $this->sendPushNotification(
            $customerUser,
            $cancelTitle,
            $cancelMessage
        );

        Log::info('NOTIFIKASI PEMBATALAN TEKNISI KE CUSTOMER BERHASIL', [
            'booking_id' => $booking->id,
            'customer_user_id' => $customerUser->id,
        ]);

    } else {

        Log::warning('AKUN CUSTOMER TIDAK DITEMUKAN UNTUK NOTIFIKASI PEMBATALAN TEKNISI', [
            'booking_id' => $booking->id,
            'customer_id' => $booking->customer_id,
        ]);
    }
}



// Kirim notifikasi ke customer ketika status servis berubah.
if (
    $user->role === 'technician'
    && !$isTechnicianResponding
    && $previousStatus !== $newStatus
) {
    $customer = $booking->customer;

    // Cari akun User milik Customer.
    $customerUser = $customer && !empty($customer->email)
        ? User::where('email', $customer->email)->first()
        : null;

    $statusMessages = [
        'en_route' => [
            'Teknisi Sedang Menuju Lokasi',
            'Teknisi sedang menuju lokasi servis Anda.',
        ],
        'in_progress' => [
            'Servis Sedang Dikerjakan',
            'Teknisi telah mulai mengerjakan servis Anda.',
        ],
        'completed' => [
            'Servis Selesai',
            'Servis Anda telah selesai dikerjakan.',
        ],
    ];

    if (isset($statusMessages[$newStatus]) && $customerUser) {
        [$title, $message] = $statusMessages[$newStatus];

        // 1. Simpan notifikasi ke database.
        Notification::create([
            'user_id' => $customerUser->id,
            'title' => $title,
            'message' => $message,
            'type' => 'booking',
            'is_read' => false,
        ]);

        // 2. Kirim push notification ke HP Customer.
        $this->sendPushNotification(
            $customerUser,
            $title,
            $message
        );
    }
}


        $refreshedBooking = $booking->fresh([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        return response()->json([
            'booking' => new BookingResource($refreshedBooking),
        ], 200);
    }

    /**
     * Submit rating and review for a completed booking.
     */
    
public function rating(
    Request $request,
    Booking $booking
): JsonResponse {
    $user = $request->user();

    $booking->loadMissing([
        'customer',
        'technician.user',
    ]);

    $customer = Customer::where(
        'email',
        $user->email
    )->first();

    if (
        !$customer
        || $booking->customer_id !== $customer->id
    ) {
        return response()->json([
            'message' => 'Hanya pelanggan dari pemesanan ini yang dapat memberi rating.',
        ], 403);
    }

    if ($booking->status !== 'completed') {
        return response()->json([
            'message' => 'Rating hanya dapat diberikan untuk servis yang sudah selesai.',
        ], 422);
    }

    $validated = $request->validate([
        'rating' => 'required|integer|min:1|max:5',
        'review' => 'nullable|string|max:1000',
    ]);

    // Simpan rating.
    $rating = Rating::updateOrCreate(
        ['booking_id' => $booking->id],
        [
            'customer_id' => $customer->id,
            'technician_id' => $booking->technician_id,
            'rating' => $validated['rating'],
            'review' => $validated['review'] ?? '',
        ]
    );

    // Kirim notifikasi hanya ketika rating pertama kali dibuat.
    if ($rating->wasRecentlyCreated) {

        $technicianUser = $booking->technician?->user;

        $stars = $validated['rating'];
        $review = trim($validated['review'] ?? '');

        $firebase = app(FirebaseNotificationService::class);

        /*
         * NOTIFIKASI CUSTOMER
         */
        $customerTitle = 'Rating Berhasil Dikirim';
        $customerMessage = 'Terima kasih! Rating dan ulasan kamu berhasil dikirim.';

        Notification::create([
            'user_id' => $user->id,
            'title' => $customerTitle,
            'message' => $customerMessage,
            'type' => 'rating',
            'is_read' => false,
        ]);

        if (!empty($user->fcm_token)) {
            try {
                $result = $firebase->sendToToken(
                    $user->fcm_token,
                    $customerTitle,
                    $customerMessage
                );

                Log::info('FCM RATING CUSTOMER BERHASIL', [
                    'user_id' => $user->id,
                    'response' => $result,
                ]);

            } catch (\Throwable $e) {
                Log::error('FCM RATING CUSTOMER GAGAL', [
                    'user_id' => $user->id,
                    'error' => $e->getMessage(),
                ]);
            }
        }

        /*
         * NOTIFIKASI TEKNISI
         */
        if ($technicianUser) {

            $technicianTitle = 'Kamu Mendapatkan Rating Baru';

            $technicianMessage =
                'Customer memberikan rating ' . $stars . '/5 bintang.';

            if ($review !== '') {
                $technicianMessage .= ' Ulasan: ' . $review;
            }

            Notification::create([
                'user_id' => $technicianUser->id,
                'title' => $technicianTitle,
                'message' => $technicianMessage,
                'type' => 'rating',
                'is_read' => false,
            ]);

            if (!empty($technicianUser->fcm_token)) {
                try {
                    $result = $firebase->sendToToken(
                        $technicianUser->fcm_token,
                        $technicianTitle,
                        $technicianMessage
                    );

                    Log::info('FCM RATING TEKNISI BERHASIL', [
                        'user_id' => $technicianUser->id,
                        'response' => $result,
                    ]);

                } catch (\Throwable $e) {
                    Log::error('FCM RATING TEKNISI GAGAL', [
                        'user_id' => $technicianUser->id,
                        'error' => $e->getMessage(),
                    ]);
                }
            }

        } else {
            Log::warning('AKUN TEKNISI TIDAK DITEMUKAN UNTUK NOTIFIKASI RATING', [
                'booking_id' => $booking->id,
            ]);
        }
    }

    $refreshed = $booking->fresh([
        'service',
        'technician',
        'customer',
        'invoice.payments',
        'rating',
    ]);

    return response()->json([
        'booking' => new BookingResource($refreshed),
    ], 200);
}

    
    
/**
 * Mengirim push notification Firebase kepada pengguna.
 */
private function sendPushNotification(
    ?User $recipient,
    string $title,
    string $message
): void {

    Log::info('PEMERIKSAAN FCM', [
        'user_id' => $recipient?->id,
        'role' => $recipient?->role,
        'has_fcm_token' => !empty($recipient?->fcm_token),
        'title' => $title,
    ]);

    if (!$recipient) {
        Log::warning('FCM GAGAL: USER PENERIMA NULL');
        return;
    }

    if (empty($recipient->fcm_token)) {
        Log::warning('FCM TOKEN KOSONG', [
            'user_id' => $recipient->id,
            'role' => $recipient->role,
        ]);
        return;
    }

    try {
        $result = app(FirebaseNotificationService::class)
            ->sendToToken(
                $recipient->fcm_token,
                $title,
                $message
            );

        Log::info('FCM BERHASIL DIKIRIM', [
            'user_id' => $recipient->id,
            'role' => $recipient->role,
            'result' => $result,
        ]);

    } catch (\Throwable $e) {
        Log::error('FCM GAGAL DIKIRIM', [
            'user_id' => $recipient->id,
            'role' => $recipient->role,
            'error' => $e->getMessage(),
        ]);
    }
}

    /**
     * Reschedule booking oleh customer
     */
    public function reschedule(Request $request, Booking $booking): JsonResponse
    {
        $user = $request->user();

        // Cek otorisasi customer
        $customer = Customer::where('email', $user->email)->first();
        if (!$customer || $booking->customer_id !== $customer->id) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses untuk mengubah jadwal pesanan ini.',
            ], 403);
        }

        // Hanya bisa reschedule jika status pending atau confirmed
        if (!in_array($booking->status, ['pending', 'confirmed'], true)) {
            return response()->json([
                'message' => 'Jadwal servis hanya dapat diubah ketika status masih pending atau dikonfirmasi.',
            ], 422);
        }

        // Validasi: minimal 30 menit dari sekarang
        $minTime = Carbon::now()->addMinutes(30);
        $validated = $request->validate([
            'scheduled_date' => 'required|date|after:' . $minTime->toIso8601String(),
        ], [
            'scheduled_date.after' => 'Jadwal servis baru minimal 30 menit dari waktu saat ini.',
        ]);

        $targetDate = Carbon::parse($validated['scheduled_date']);

        // Cek bentrok jadwal jika ada teknisi yang ditugaskan
        if ($booking->technician_id) {
            $rangeStart = $targetDate->copy()->subMinutes(90);
            $rangeEnd = $targetDate->copy()->addMinutes(90);

            $conflict = Booking::where('technician_id', $booking->technician_id)
                ->where('id', '!=', $booking->id)
                ->whereIn('status', ['pending', 'confirmed', 'in_progress'])
                ->whereBetween('scheduled_date', [$rangeStart, $rangeEnd])
                ->first();

            if ($conflict) {
                $conflictTime = Carbon::parse($conflict->scheduled_date)->format('H:i');
                return response()->json([
                    'message' => 'Teknisi sudah memiliki jadwal servis lain pada jam ' . $conflictTime . ' WIB. Silakan pilih waktu lain.',
                ], 422);
            }
        }

        $booking->update([
            'scheduled_date' => $targetDate->format('Y-m-d H:i:s'),
        ]);

        $formattedDate = Carbon::parse($validated['scheduled_date'])->translatedFormat('d M Y, H:i');
        $serviceName = $booking->service ? $booking->service->name : 'Layanan Servis';

        // 1. Kirim notifikasi ke teknisi yang ditugaskan (jika ada)
        if ($booking->technician_id) {
            NotificationService::sendToTechnician(
                $booking->technician_id,
                'Perubahan Jadwal Servis',
                'Pelanggan ' . ($customer->name ?? '') . ' mengubah jadwal servis #' . $booking->id . ' menjadi ' . $formattedDate . ' WIB.',
                'reschedule'
            );
        }

        // 2. Kirim notifikasi konfirmasi ke customer yang melakukan reschedule
        NotificationService::sendToCustomer(
            $customer,
            'Jadwal Servis Berhasil Diubah',
            'Jadwal servis #' . $booking->id . ' (' . $serviceName . ') berhasil diperbarui menjadi ' . $formattedDate . ' WIB. Teknisi kami akan datang sesuai jadwal baru ini.',
            'reschedule'
        );

        $refreshedBooking = $booking->fresh([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        return response()->json([
            'message' => 'Jadwal servis berhasil diperbarui.',
            'booking' => new BookingResource($refreshedBooking),
        ], 200);
    }

    /**
     * Edit pemesanan lengkap (layanan, teknisi, jadwal, catatan) saat status masih pending.
     */
    public function update(Request $request, Booking $booking): JsonResponse
    {
        $user = $request->user();
        $customer = Customer::where('email', $user->email)->first();

        if (!$customer || $booking->customer_id !== $customer->id) {
            return response()->json([
                'message' => 'Anda tidak memiliki akses untuk mengubah pemesanan ini.',
            ], 403);
        }

        if ($booking->status !== 'pending') {
            return response()->json([
                'message' => 'Pemesanan hanya dapat diedit ketika status masih Pending.',
            ], 422);
        }

        $minTime = Carbon::now()->addMinutes(30);
        $validated = $request->validate([
            'service_id' => 'required|exists:services,id',
            'technician_id' => 'nullable|exists:technicians,id',
            'scheduled_date' => 'required|date|after:' . $minTime->toIso8601String(),
            'notes' => 'nullable|string|max:500',
        ], [
            'scheduled_date.after' => 'Jadwal servis minimal 30 menit dari waktu saat ini.',
        ]);

        $service = Service::findOrFail($validated['service_id']);
        $targetDate = Carbon::parse($validated['scheduled_date']);

        if (!empty($validated['technician_id'])) {
            $conflict = Booking::where('technician_id', $validated['technician_id'])
                ->where('id', '!=', $booking->id)
                ->whereIn('status', ['pending', 'confirmed', 'en_route', 'in_progress'])
                ->where('scheduled_date', '>=', $targetDate->copy()->subHours(2))
                ->where('scheduled_date', '<=', $targetDate->copy()->addHours(2))
                ->first();

            if ($conflict) {
                $conflictTime = Carbon::parse($conflict->scheduled_date)->format('H:i');
                return response()->json([
                    'message' => 'Teknisi sudah memiliki jadwal servis lain pada jam ' . $conflictTime . ' WIB.',
                ], 422);
            }
        }

        $booking->update([
            'service_id' => $service->id,
            'technician_id' => $validated['technician_id'] ?? null,
            'scheduled_date' => $targetDate->format('Y-m-d H:i:s'),
            'notes' => $validated['notes'] ?? null,
            'total_price' => $service->price,
        ]);

        $refreshedBooking = $booking->fresh([
            'service',
            'technician',
            'customer',
            'invoice.payments',
            'rating',
        ]);

        return response()->json([
            'message' => 'Pemesanan berhasil diperbarui.',
            'booking' => new BookingResource($refreshedBooking),
        ], 200);
    }
}