<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\User;
use App\Notifications\BookingCreatedNotification;
use App\Notifications\BookingStatusNotification;

class BookingNotifier
{
    /**
     * Send database notifications when a booking is created:
     * - Customer user who owns the booking
     * - All admin users
     * - Assigned technician's user account (if selected)
     */
    public function notifyCreated(Booking $booking): void
    {
        $booking->loadMissing(['customer', 'service', 'technician.user']);

        $notification = new BookingCreatedNotification($booking);
        $notifiedUserIds = [];

        // 1. Notify customer
        if ($booking->customer?->email) {
            $customerUser = User::where('email', $booking->customer->email)->first();
            if ($customerUser) {
                $customerUser->notify($notification);
                $notifiedUserIds[] = $customerUser->id;
            }
        }

        // 2. Notify assigned technician (if any)
        if ($booking->technician) {
            $techUser = $booking->technician->user
                ?? User::where('email', $booking->technician->email)->first();

            if ($techUser && !in_array($techUser->id, $notifiedUserIds, true)) {
                $techUser->notify($notification);
                $notifiedUserIds[] = $techUser->id;
            }
        }

        // 3. Notify all admins
        User::where('role', 'admin')->each(function (User $admin) use ($notification, &$notifiedUserIds) {
            if (!in_array($admin->id, $notifiedUserIds, true)) {
                $admin->notify($notification);
                $notifiedUserIds[] = $admin->id;
            }
        });
    }

    /**
     * Send database notification to the customer when booking status changes.
     */
    public function notifyStatusChanged(Booking $booking): void
    {
        $booking->loadMissing(['customer', 'service', 'technician', 'invoice']);

        if (!$booking->customer?->email) {
            return;
        }

        $customerUser = User::where('email', $booking->customer->email)->first();
        if ($customerUser) {
            $customerUser->notify(new BookingStatusNotification($booking));
        }
    }
}
