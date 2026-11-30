<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AiChatTurn;
use App\Models\AiConversation;
use App\Models\Service;
use App\Models\User;
use App\Services\Ai\ChatService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AiChatController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        return response()->json(AiConversation::where('user_id', $request->user()->id)
            ->latest('updated_at')->simplePaginate(20));
    }

    public function store(Request $request): JsonResponse
    {
        $conversation = DB::transaction(function () use ($request) {
            User::whereKey($request->user()->id)->lockForUpdate()->firstOrFail();
            abort_if(AiConversation::where('user_id', $request->user()->id)->count() >= 20, 422, 'Batas percakapan tercapai. Hapus percakapan lama.');

            return AiConversation::create(['user_id' => $request->user()->id]);
        });

        return response()->json(['data' => $conversation], 201);
    }

    public function show(Request $request, string $conversation): JsonResponse
    {
        $owned = AiConversation::where('user_id', $request->user()->id)->findOrFail($conversation);
        $turns = $owned->turns()->orderBy('id')->simplePaginate(20);

        return response()->json([
            'data' => $turns->map(fn ($turn) => $this->present($turn)),
            'next_page_url' => $turns->nextPageUrl(),
        ]);
    }

    public function send(Request $request, string $conversation, ChatService $chat): JsonResponse
    {
        $data = $request->validate([
            'request_id' => 'required|uuid',
            'message' => ['required', 'string', 'max:2000', function ($attribute, $value, $fail) {
                if (trim($value) === '') {
                    $fail('Pesan wajib diisi.');
                }
            }],
            'provider' => 'prohibited',
            'model' => 'prohibited',
            'messages' => 'prohibited',
            'system' => 'prohibited',
            'base_url' => 'prohibited',
        ]);
        $turn = $chat->send($request->user(), $conversation, $data['request_id'], trim($data['message']));

        return response()->json(['data' => $this->present($turn)]);
    }

    public function destroy(Request $request, string $conversation): JsonResponse
    {
        DB::transaction(function () use ($request, $conversation) {
            $owned = AiConversation::where('user_id', $request->user()->id)->lockForUpdate()->findOrFail($conversation);
            abort_if($owned->busy_until?->isFuture(), 409, 'Tunggu pesan selesai diproses.');
            $owned->delete();
        });

        return response()->json(['message' => 'Percakapan dihapus.']);
    }

    private function present(AiChatTurn $turn): array
    {
        return [
            'request_id' => $turn->request_id,
            'status' => $turn->status,
            'message' => $turn->user_message,
            'reply' => $turn->assistant_reply,
            'services' => Service::whereIn('id', $turn->service_ids ?? [])->get(['id', 'name', 'price', 'duration_minutes']),
            'error_code' => $turn->error_code,
            'created_at' => $turn->created_at,
        ];
    }
}
