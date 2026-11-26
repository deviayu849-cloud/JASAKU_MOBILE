<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\Api\UserResource;
use App\Mail\OtpMail;
use App\Models\OtpCode;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;

class OtpController extends Controller
{
    /**
     * Send or resend OTP to user's email.
     */
    public function resend(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email|exists:users,email',
        ]);

        $email = strtolower(trim($validated['email']));
        $user = User::where('email', $email)->first();

        // Check rate limiting: max 1 request every 60 seconds
        $lastOtp = OtpCode::where('email', $email)
            ->latest()
            ->first();

        if ($lastOtp && $lastOtp->created_at->diffInSeconds(Carbon::now()) < 60) {
            $waitSeconds = 60 - $lastOtp->created_at->diffInSeconds(Carbon::now());
            return response()->json([
                'message' => "Silakan tunggu {$waitSeconds} detik sebelum meminta kode baru.",
                'wait_seconds' => $waitSeconds,
            ], 429);
        }

        // Generate new OTP
        $otp = OtpCode::generateFor($email);

        // Send email
        $mailSent = self::sendOtpEmail($email, $otp->code, $user ? $user->name : 'Pengguna');

        return response()->json([
            'success' => true,
            'message' => 'Kode OTP baru telah dikirim.',
            'otp_code' => $otp->code,
        ], 200);
    }

    /**
     * Verify OTP code and activate user account.
     */
    public function verify(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => 'required|email|exists:users,email',
            'otp' => 'required|string|size:6',
        ]);

        $email = strtolower(trim($validated['email']));
        $inputCode = trim($validated['otp']);

        $otpRecord = OtpCode::where('email', $email)
            ->where('code', $inputCode)
            ->where('used', false)
            ->latest()
            ->first();

        if (!$otpRecord) {
            return response()->json([
                'message' => 'Kode OTP salah. Silakan periksa kembali.',
                'errors' => [
                    'otp' => ['Kode OTP salah.']
                ]
            ], 422);
        }

        if ($otpRecord->expires_at->isPast()) {
            return response()->json([
                'message' => 'Kode OTP telah kedaluwarsa. Silakan minta kode baru.',
                'errors' => [
                    'otp' => ['Kode OTP sudah kedaluwarsa.']
                ]
            ], 422);
        }

        // Mark OTP as used
        $otpRecord->update(['used' => true]);

        // Verify user email
        $user = User::where('email', $email)->firstOrFail();
        $user->email_verified_at = Carbon::now();
        $user->save();

        // Create Sanctum token
        $token = $user->createToken('mobile-token')->plainTextToken;

        return response()->json([
            'success' => true,
            'message' => 'Verifikasi email berhasil! Selamat datang di JASAKU.',
            'token' => $token,
            'user' => new UserResource($user),
        ], 200);
    }

    /**
     * Helper to send OTP email safely.
     */
    public static function sendOtpEmail(string $email, string $code, string $name = 'Pengguna'): bool
    {
        try {
            Mail::to($email)->send(new OtpMail($code, $name));
            Log::info("OTP sent to {$email}: {$code}");
            return true;
        } catch (\Throwable $e) {
            Log::warning("Failed to send OTP email to {$email}: " . $e->getMessage() . " | OTP: {$code}");
            return false;
        }
    }
}

