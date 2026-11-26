<?php

namespace App\Http\Controllers;

use App\Models\Notification;
use Illuminate\Http\Request;

class TechnicianNotificationController extends Controller
{
    /**
     * Menampilkan notifikasi milik teknisi yang sedang login dengan filter dan statistik.
     */
    public function index(Request $request)
    {
        $userId = auth()->id();
        $filter = $request->get('filter', 'all');
        $type = $request->get('type', 'all');

        $query = Notification::where('user_id', $userId)->latest();

        if ($filter === 'unread') {
            $query->where('is_read', false);
        } elseif ($filter === 'read') {
            $query->where('is_read', true);
        }

        if ($type !== 'all' && !empty($type)) {
            $query->where('type', $type);
        }

        $notifications = $query->paginate(10)->withQueryString();

        $totalCount = Notification::where('user_id', $userId)->count();
        $unreadCount = Notification::where('user_id', $userId)->where('is_read', false)->count();
        $readCount = Notification::where('user_id', $userId)->where('is_read', true)->count();

        // Hitung juga per tipe untuk filter tambahan jika diperlukan
        $typeCounts = [
            'booking' => Notification::where('user_id', $userId)->where('type', 'booking')->count(),
            'payment' => Notification::where('user_id', $userId)->where('type', 'payment')->count(),
            'rating' => Notification::where('user_id', $userId)->where('type', 'rating')->count(),
            'cancellation' => Notification::where('user_id', $userId)->whereIn('type', ['cancellation', 'cancel'])->count(),
        ];

        return view('technician.notifications.index', compact(
            'notifications',
            'filter',
            'type',
            'totalCount',
            'unreadCount',
            'readCount',
            'typeCounts'
        ));
    }

    /**
     * Menandai notifikasi milik teknisi sebagai sudah dibaca.
     */
    public function markAsRead($id)
    {
        $notification = Notification::where('user_id', auth()->id())
            ->findOrFail($id);

        $notification->update([
            'is_read' => true,
        ]);

        return back()->with('success', 'Notifikasi berhasil ditandai sudah dibaca.');
    }

    /**
     * Menandai semua notifikasi milik teknisi sebagai sudah dibaca.
     */
    public function markAllAsRead()
    {
        Notification::where('user_id', auth()->id())
            ->where('is_read', false)
            ->update([
                'is_read' => true,
            ]);

        return back()->with('success', 'Semua notifikasi berhasil ditandai sudah dibaca.');
    }

    /**
     * Menghapus notifikasi tertentu.
     */
    public function destroy($id)
    {
        $notification = Notification::where('user_id', auth()->id())
            ->findOrFail($id);

        $notification->delete();

        return back()->with('success', 'Notifikasi berhasil dihapus.');
    }

    /**
     * Menghapus semua notifikasi yang sudah dibaca.
     */
    public function clearRead()
    {
        $deleted = Notification::where('user_id', auth()->id())
            ->where('is_read', true)
            ->delete();

        return back()->with('success', "Sebanyak {$deleted} notifikasi yang sudah dibaca berhasil dibersihkan.");
    }
}
