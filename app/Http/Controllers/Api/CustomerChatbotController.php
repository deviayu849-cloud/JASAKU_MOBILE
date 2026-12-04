<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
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

        // Enrich each action with a mobile-friendly target key & params
        // while keeping the exact Web reply, actions, and suggestions intact.
        $actions = [];
        foreach (($response['actions'] ?? []) as $act) {
            $url = (string) ($act['url'] ?? '');
            $parsed = parse_url($url);
            $path = $parsed['path'] ?? '';
            $query = [];
            if (!empty($parsed['query'])) {
                parse_str($parsed['query'], $query);
            }

            $target = 'services';
            $params = [];

            if (preg_match('#/customer/invoices/(\d+)/checkout#', $path, $m)) {
                $target = 'invoice_checkout';
                $params['invoice_id'] = (int) $m[1];
            } elseif (str_contains($path, '/customer/invoices')) {
                $target = 'invoices';
            } elseif (str_contains($path, '/customer/bookings/create')) {
                $target = 'booking_create';
                if (!empty($query['service_id'])) {
                    $params['service_id'] = (int) $query['service_id'];
                }
                if (!empty($query['category'])) {
                    $params['category'] = (string) $query['category'];
                }
            } elseif (str_contains($path, '/customer/bookings')) {
                $target = 'bookings';
            } elseif (str_contains($path, '/customer/services')) {
                $target = 'services';
                if (!empty($query['category'])) {
                    $params['category'] = (string) $query['category'];
                }
            } elseif (str_contains($path, '/profile/forgot-password')) {
                $target = 'forgot_password';
            } elseif (str_contains($path, '/profile/edit-password')) {
                $target = 'change_password';
            } elseif (str_contains($path, '/profile/edit')) {
                $target = 'edit_profile';
            }

            $actions[] = [
                'label' => (string) ($act['label'] ?? ''),
                'url' => $url,
                'target' => $target,
                'params' => $params,
            ];
        }

        return response()->json([
            'reply' => $response['reply'] ?? '',
            'recommended_services' => $response['recommended_services'] ?? [],
            'actions' => $actions,
            'suggestions' => $response['suggestions'] ?? [],
            'source' => $response['source'] ?? 'local',
        ]);
    }
}
