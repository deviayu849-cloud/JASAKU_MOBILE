<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\Api\UserResource;
use App\Models\Customer;
use App\Models\Technician;
use App\Models\User;
use App\Models\OtpCode;
use App\Http\Controllers\Api\OtpController;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use App\Services\NotificationService;

class AuthController extends Controller
{
    /**
     * Authenticate mobile user via email and password.
     */
    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'password' => 'required|string',
        ]);

        $user = User::where('email', strtolower(trim($validated['email'])))->first();

        if (!$user || !$user->verifyPassword($validated['password'])) {
            return response()->json([
                'message' => 'Email atau password salah.',
                'errors' => [
                    'email' => ['Kredensial yang diberikan tidak cocok dengan data kami.']
                ]
            ], 422);
        }

        // Akun Admin hanya dapat login melalui Web, tidak diizinkan di aplikasi Mobile
        if ($user->role === 'admin') {
            return response()->json([
                'message' => 'Akun Admin hanya dapat diakses melalui Web JASAKU, tidak bisa login di aplikasi mobile.',
            ], 403);
        }

        // Jika akun baru dengan OTP belum diverifikasi
        if ($user->email_verified_at === null && OtpCode::where('email', $user->email)->exists()) {
            $otp = OtpCode::generateFor($user->email);
            OtpController::sendOtpEmail($user->email, $otp->code, $user->name);
            return response()->json([
                'otp_required' => true,
                'email' => $user->email,
                'message' => 'Akun belum diverifikasi. Kode OTP telah dikirim.',
                'otp_code' => $otp->code,
            ], 403);
        }

        $token = $user->createToken('mobile-token')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => new UserResource($user),
        ], 200);
    }

    /**
     * Register a new customer via mobile app.
     */
    public function register(Request $request): JsonResponse
    {
        $email = strtolower(trim($request->email ?? ''));
        $existingUser = User::where('email', $email)->first();

        if ($existingUser && $existingUser->email_verified_at !== null) {
            return response()->json([
                'message' => 'Email ini sudah terdaftar.',
                'errors' => [
                    'email' => ['Email ini sudah terdaftar. Silakan login.']
                ]
            ], 422);
        }

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255',
            'password' => 'required|string|min:8|confirmed',
            'phone' => 'required|string|max:20',
            'address' => 'required|string|max:500',
        ]);

        $user = DB::transaction(function () use ($validated, $existingUser) {
            if ($existingUser) {
                $existingUser->update([
                    'name' => $validated['name'],
                    'password' => Hash::make($validated['password']),
                    'role' => 'customer',
                    'email_verified_at' => null,
                ]);

                Customer::updateOrCreate(
                    ['email' => $validated['email']],
                    [
                        'name' => $validated['name'],
                        'phone' => $validated['phone'],
                        'address' => $validated['address'],
                    ]
                );

                return $existingUser;
            }

            $user = User::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'password' => Hash::make($validated['password']),
                'role' => 'customer',
                'email_verified_at' => null,
            ]);

            Customer::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'address' => $validated['address'],
            ]);

            return $user;
        });

        // Generate OTP
        $otp = OtpCode::generateFor($user->email);

        // Send OTP email
        OtpController::sendOtpEmail($user->email, $otp->code, $user->name);

        return response()->json([
            'otp_required' => true,
            'email' => $user->email,
            'message' => 'Pendaftaran berhasil! Kode OTP telah dikirim.',
            'otp_code' => $otp->code,
        ], 201);
    }

    /**
     * Register a new provider (technician) via mobile app.
     */
    public function registerProvider(Request $request): JsonResponse
    {
        $email = strtolower(trim($request->email ?? ''));
        $existingUser = User::where('email', $email)->first();

        if ($existingUser && $existingUser->email_verified_at !== null) {
            return response()->json([
                'message' => 'Email ini sudah terdaftar.',
                'errors' => [
                    'email' => ['Email ini sudah terdaftar. Silakan login.']
                ]
            ], 422);
        }

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => 'required|email|max:255',
            'password' => 'required|string|min:8|confirmed',
            'phone' => 'required|string|max:20',
            'address' => 'required|string|max:500',
            'specialization' => 'nullable|string|max:255',
        ]);

        $user = DB::transaction(function () use ($validated, $existingUser) {
            if ($existingUser) {
                $existingUser->update([
                    'name' => $validated['name'],
                    'password' => Hash::make($validated['password']),
                    'role' => 'technician',
                    'email_verified_at' => null,
                ]);

                Technician::updateOrCreate(
                    ['email' => $validated['email']],
                    [
                        'user_id' => $existingUser->id,
                        'name' => $validated['name'],
                        'phone' => $validated['phone'],
                        'address' => $validated['address'],
                        'specialization' => $validated['specialization'] ?? 'AC Maintenance',
                        'status' => 'available',
                    ]
                );

                return $existingUser;
            }

            $user = User::create([
                'name' => $validated['name'],
                'email' => $validated['email'],
                'password' => Hash::make($validated['password']),
                'role' => 'technician',
                'email_verified_at' => null,
            ]);

            Technician::create([
                'user_id' => $user->id,
                'name' => $validated['name'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'address' => $validated['address'],
                'specialization' => $validated['specialization'] ?? 'AC Maintenance',
                'status' => 'available',
            ]);

            return $user;
        });

        // Generate OTP
        $otp = OtpCode::generateFor($user->email);

        // Send OTP email
        OtpController::sendOtpEmail($user->email, $otp->code, $user->name);

        return response()->json([
            'otp_required' => true,
            'email' => $user->email,
            'message' => 'Pendaftaran mitra teknisi berhasil! Kode OTP telah dikirim.',
            'otp_code' => $otp->code,
        ], 201);
    }

    /**
     * Handle Google OAuth login from mobile client.
     */
    public function googleLoginMobile(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email',
            'name' => 'required|string|max:255',
            'id_token' => 'required|string',
        ]);

        $email = strtolower(trim($validated['email']));

        $user = User::where('email', $email)->first();

        if (!$user) {
            $user = DB::transaction(function () use ($validated, $email) {
                $createdUser = User::create([
                    'name' => $validated['name'],
                    'email' => $email,
                    'password' => Hash::make('google_' . uniqid('', true)),
                    'role' => 'customer',
                    'provider' => 'google',
                    'provider_id' => substr(hash('sha256', $validated['id_token']), 0, 32),
                ]);

                Customer::create([
                    'name' => $validated['name'],
                    'email' => $email,
                    'phone' => '',
                    'address' => '',
                ]);

                return $createdUser;
            });
        }

        if ($user->role === 'admin') {
            return response()->json([
                'message' => 'Akun Admin hanya dapat diakses melalui Web JASAKU, tidak bisa login di aplikasi mobile.',
            ], 403);
        }

        $token = $user->createToken('mobile-token')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => new UserResource($user),
        ], 200);
    }

    /**
     * Get authenticated user profile.
     */
    public function profile(Request $request): JsonResponse
    {
        return response()->json([
            'user' => new UserResource($request->user()),
        ], 200);
    }

    /**
     * Update user profile information.
     */
   public function updateProfile(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'email' => ['required', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id)],
            'phone' => 'required|string|max:20',
            'address' => 'required|string|max:500',
            'city' => 'nullable|string|max:100',
            'postal_code' => 'nullable|string|max:20',
            'specialization' => 'nullable|string|max:255',
            'description' => 'nullable|string|max:500',
            'years_experience' => 'nullable|integer|min:0',
        ]);

        
        DB::transaction(function () use ($user, $validated) {
            $oldEmail = $user->email;

            $user->update([
                'name' => $validated['name'],
                'email' => $validated['email'],
            ]);

            if ($user->role === 'customer') {
                Customer::updateOrCreate(
                    ['email' => $oldEmail],
                    [
                        'name' => $validated['name'],
                        'email' => $validated['email'],
                        'phone' => $validated['phone'],
                        'address' => $validated['address'],
                        'city' => $validated['city'] ?? null,
                        'postal_code' => $validated['postal_code'] ?? null,
                    ]
                );
            } elseif ($user->role === 'technician') {
                Technician::updateOrCreate(
                    ['user_id' => $user->id],
                    [
                        'name' => $validated['name'],
                        'email' => $validated['email'],
                        'phone' => $validated['phone'],
                        'address' => $validated['address'],
                        'specialization' => $validated['specialization'] ?? null,
                        'description' => $validated['description'] ?? null,
                        'years_experience' => $validated['years_experience'] ?? 0,
                    ]
                );
            }
        });

        return response()->json([
            'message' => 'Profil berhasil diperbarui.',
            'user' => new UserResource($user->fresh()),
        ], 200);
    }

    /**
     * Toggle or update technician availability status (available / inactive).
     */
    public function updateTechnicianStatus(Request $request): JsonResponse
    {
        $user = $request->user();

        if ($user->role !== 'technician') {
            return response()->json(['message' => 'Hanya teknisi yang dapat mengubah status ketersediaan.'], 403);
        }

        $validated = $request->validate([
            'status' => 'required|in:available,inactive,busy',
        ]);

        $technician = Technician::where('user_id', $user->id)->first()
            ?? Technician::where('email', $user->email)->first();

        if (!$technician) {
            return response()->json(['message' => 'Data teknisi tidak ditemukan.'], 404);
        }

        $technician->update(['status' => $validated['status']]);

        return response()->json([
            'message' => $validated['status'] === 'available'
                ? 'Status diubah: Siap bertugas menerima pesanan.'
                : 'Status diubah: Sedang libur / tidak bertugas hari ini.',
            'status' => $validated['status'],
            'user' => new UserResource($user->fresh()),
        ], 200);
    }

    /**
     * Change user email with password confirmation.
     */
    public function changeEmail(Request $request): JsonResponse
    {
        $user = $request->user();

        $validated = $request->validate([
            'email' => 'required|email|max:255|unique:users,email,' . $user->id,
            'password' => 'required|string',
        ]);

        if (!Hash::check($validated['password'], $user->password)) {
            throw ValidationException::withMessages([
                'password' => ['Password konfirmasi tidak sesuai.'],
            ]);
        }

        $user->update([
            'email' => $validated['email'],
        ]);

        Customer::where('user_id', $user->id)->update([
            'email' => $validated['email'],
        ]);

        Technician::where('user_id', $user->id)->update([
            'email' => $validated['email'],
        ]);

        return response()->json([
            'message' => 'Email berhasil diperbarui.',
            'user' => new UserResource($user->fresh()),
        ], 200);
    }

    /**
     * Change user password.
     */
    public function changePassword(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'current_password' => 'required|string',
            'new_password' => 'required|string|min:8|confirmed',
        ]);

        $user = $request->user();

        if (!Hash::check($validated['current_password'], $user->password)) {
            throw ValidationException::withMessages([
                'current_password' => ['Password saat ini tidak sesuai.'],
            ]);
        }

        $user->update([
            'password' => Hash::make($validated['new_password']),
        ]);

        return response()->json([
            'message' => 'Password berhasil diperbarui.',
        ], 200);
    }

    /**
     * Tahap 1a: Generate 5-character CAPTCHA code for authenticated user's Lupa Password flow.
     */
    public function forgotPasswordCaptcha(Request $request): JsonResponse
    {
        $user = $request->user();
        $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        $code = '';
        for ($i = 0; $i < 5; $i++) {
            $code .= $chars[random_int(0, strlen($chars) - 1)];
        }

        $token = bin2hex(random_bytes(16));
        Cache::put("fp_captcha:{$user->id}:{$token}", $code, now()->addMinutes(10));

        return response()->json([
            'captcha_token' => $token,
            'code' => $code,
        ], 200);
    }

    /**
     * Tahap 1b: Verify CAPTCHA and return a short-lived reset_token for Tahap 2.
     */
    public function verifyForgotPasswordCaptcha(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'captcha_token' => 'required|string',
            'captcha_code' => 'required|string|size:5',
        ]);

        $cacheKey = "fp_captcha:{$user->id}:{$validated['captcha_token']}";
        $expected = Cache::get($cacheKey);

        if (!$expected || strtoupper(trim($validated['captcha_code'])) !== strtoupper((string) $expected)) {
            throw ValidationException::withMessages([
                'captcha_code' => ['Kode CAPTCHA tidak sesuai atau sudah kadaluarsa. Silakan coba lagi.'],
            ]);
        }

        Cache::forget($cacheKey);

        $resetToken = bin2hex(random_bytes(20));
        Cache::put("fp_reset:{$user->id}:{$resetToken}", true, now()->addMinutes(10));

        return response()->json([
            'message' => 'CAPTCHA berhasil diverifikasi. Silakan buat password baru.',
            'reset_token' => $resetToken,
        ], 200);
    }

    /**
     * Tahap 2: Reset password using verified reset_token (without needing current_password).
     */
    public function resetForgotPassword(Request $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validate([
            'reset_token' => 'required|string',
            'password' => 'required|string|min:8|confirmed',
        ]);

        $resetKey = "fp_reset:{$user->id}:{$validated['reset_token']}";
        if (!Cache::get($resetKey)) {
            return response()->json([
                'message' => 'Sesi verifikasi CAPTCHA sudah habis. Silakan ulangi Tahap 1.',
            ], 422);
        }

        $user->update([
            'password' => Hash::make($validated['password']),
        ]);

        Cache::forget($resetKey);

        return response()->json([
            'message' => 'Password baru berhasil disimpan.',
        ], 200);
    }

    /**
     * Revoke mobile Sanctum token.
     */
    public function logout(Request $request): JsonResponse
    {
        if ($request->user() && $request->user()->currentAccessToken()) {
            $request->user()->currentAccessToken()->delete();
        }

        // Send logout notification to the user (including technicians)
        NotificationService::sendToUser($request->user(), 'Logout Berhasil', 'Anda telah keluar dari aplikasi.', 'logout');

        return response()->json([
            'message' => 'Logout berhasil.',
        ], 200);
    }
}
