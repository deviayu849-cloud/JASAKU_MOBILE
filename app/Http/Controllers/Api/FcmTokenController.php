<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FcmTokenController extends Controller
{
    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'fcm_token' => 'required|string|max:4096',
        ]);

        $user = $request->user();

        $user->fcm_token = $validated['fcm_token'];
        $user->save();

        return response()->json([
    'success' => true,
    'message' => 'Token FCM berhasil disimpan.',
    'user_id' => $user->id,
    'email' => $user->email,
    'has_fcm_token' => !empty($user->fresh()->fcm_token),
], 200);
    }
}
