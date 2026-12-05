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
                $this->deliver($customerUser, $notification, 'booking');
                $notifiedUserIds[] = $customerUser->id;
            }
        }

        // 2. Notify assigned technician (if any)
        if ($booking->technician) {
            $techUser = $booking->technician->user
                ?? User::where('email', $booking->technician->email)->first();

            if ($techUser && !in_array($techUser->id, $notifiedUserIds, true)) {
                $this->deliver($techUser, $notification, 'booking');
                $notifiedUserIds[] = $techUser->id;
            }
        }

        // 3. Notify all admins
        User::where('role', 'admin')->each(function (User $admin) use ($notification, &$notifiedUserIds) {
            if (!in_array($admin->id, $notifiedUserIds, true)) {
                $this->deliver($admin, $notification, 'booking');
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
            $type = $booking->status === 'cancelled' ? 'cancellation' : 'booking';
            $this->deliver($customerUser, new BookingStatusNotification($booking), $type);
        }
    }

    /**
     * Deliver notification to Web (web_notifications) and Mobile (in-app + Firebase FCM push).
     */
    private function deliver(
        User $user,
        BookingCreatedNotification|BookingStatusNotification $notification,
        string $type = 'booking'
    ): void {
        $user->notify($notification);

        $payload = $notification->toArray($user);
        if (!empty($payload['title']) && !empty($payload['message'])) {
            NotificationService::sendToUser(
                $user,
                (string) $payload['title'],
                (string) $payload['message'],
                $type,
                alsoWeb: false
            );
        }
    }
}
