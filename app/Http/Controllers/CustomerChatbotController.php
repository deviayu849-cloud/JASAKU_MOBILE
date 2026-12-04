<?php

namespace App\Http\Controllers;

use App\Services\CustomerChatbotService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CustomerChatbotController extends Controller
{
    public function __construct(private readonly CustomerChatbotService $chatbotService)
    {
    }

    public function message(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'message' => 'required|string|max:500',
            'history' => 'sometimes|array|max:10',
            'history.*.sender' => 'required_with:history|string|in:user,bot',
            'history.*.text' => 'required_with:history|string|max:600',
        ], [
            'message.required' => 'Pesan tidak boleh kosong.',
            'message.max' => 'Pesan maksimal 500 karakter.',
        ]);

        $response = $this->chatbotService->reply(
            $request->user(),
            $validated['message'],
            enableAi: true,
            history: $validated['history'] ?? []
        );

        // Attach direct booking URL to each recommended service for Web cards
        $recommendedServices = array_map(function (array $svc) {
            return $svc + [
                'booking_url' => route('customer.bookings.create', ['service_id' => $svc['id']]),
            ];
        }, $response['recommended_services'] ?? []);

        return response()->json([
            'reply' => $response['reply'] ?? '',
            'recommended_services' => $recommendedServices,
            'actions' => $response['actions'] ?? [],
            'suggestions' => $response['suggestions'] ?? [],
            'source' => $response['source'] ?? 'local',
        ]);
    }
}
