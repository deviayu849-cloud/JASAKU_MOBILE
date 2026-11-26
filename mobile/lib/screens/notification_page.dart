import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/app_notification.dart';
import '../services/api_service.dart';

class NotificationPage extends StatefulWidget {
  final bool isTechnician;

  const NotificationPage({
    super.key,
    this.isTechnician = false,
  });

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  List<AppNotification> notifications = [];
  bool isLoading = true;
  String activeFilter = 'all'; // 'all', 'unread', 'booking', 'payment', 'rating'

  int get unreadCount =>
      notifications.where((notif) => !notif.isRead).length;

  int get readCount =>
      notifications.where((notif) => notif.isRead).length;

  List<AppNotification> get filteredNotifications {
    switch (activeFilter) {
      case 'unread':
        return notifications.where((n) => !n.isRead).toList();
      case 'booking':
        return notifications
            .where((n) =>
                n.type?.toLowerCase() == 'booking' ||
                n.type?.toLowerCase() == 'order' ||
                n.type?.toLowerCase() == 'reschedule' ||
                n.type?.toLowerCase() == 'cancellation' ||
                n.type?.toLowerCase() == 'cancelled')
            .toList();
      case 'payment':
        return notifications
            .where((n) => n.type?.toLowerCase() == 'payment')
            .toList();
      case 'rating':
        return notifications
            .where((n) => n.type?.toLowerCase() == 'rating')
            .toList();
      default:
        return notifications;
    }
  }

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  // Mengambil notifikasi dari server.
  Future<void> loadNotifications() async {
    try {
      final result = await ApiService.getNotifications();

      if (!mounted) return;

      setState(() {
        notifications = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat notifikasi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Menandai satu notifikasi sebagai sudah dibaca.
  Future<void> markAsRead(AppNotification notif) async {
    if (notif.isRead) return;

    try {
      await ApiService.markNotificationAsRead(notif.id);

      if (!mounted) return;

      setState(() {
        final index = notifications.indexWhere((item) => item.id == notif.id);
        if (index != -1) {
          notifications[index] = notif.copyWith(isRead: true);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status notifikasi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Menandai semua notifikasi sebagai sudah dibaca.
  Future<void> markAllAsRead() async {
    if (unreadCount == 0) return;

    try {
      await ApiService.markAllNotificationsAsRead();

      if (!mounted) return;

      setState(() {
        notifications = notifications
            .map((notif) => notif.copyWith(isRead: true))
            .toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi ditandai sudah dibaca'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menandai semua notifikasi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Menghapus notifikasi tertentu.
  Future<void> deleteNotification(AppNotification notif) async {
    try {
      await ApiService.deleteNotification(notif.id);

      if (!mounted) return;

      setState(() {
        notifications.removeWhere((item) => item.id == notif.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifikasi berhasil dihapus'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus notifikasi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Menghapus notifikasi yang sudah dibaca.
  Future<void> clearReadNotifications() async {
    if (readCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada notifikasi yang sudah dibaca untuk dibersihkan'),
        ),
      );
      return;
    }

    try {
      await ApiService.clearAllNotifications(onlyRead: true);

      if (!mounted) return;

      setState(() {
        notifications.removeWhere((n) => n.isRead);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notifikasi yang sudah dibaca berhasil dibersihkan'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membersihkan notifikasi: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // Detail Modal Bottom Sheet
  void showNotificationDetail(AppNotification notif) {
    markAsRead(notif);

    final styleInfo = _getTypeStyle(notif.type);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: styleInfo.bgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      styleInfo.icon,
                      color: styleInfo.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: styleInfo.bgColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            styleInfo.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: styleInfo.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDateTime(notif.createdAt),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                notif.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: SelectableText(
                  notif.message,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        deleteNotification(notif);
                      },
                      icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 18),
                      label: const Text(
                        'Hapus',
                        style: TextStyle(color: AppColors.danger),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.danger),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  _TypeStyle _getTypeStyle(String? type) {
    final t = type?.toLowerCase() ?? 'system';
    if (t == 'booking' || t == 'order') {
      return _TypeStyle(
        icon: Icons.handyman_rounded,
        color: AppColors.primary,
        bgColor: AppColors.primaryLight,
        label: 'Pesanan Servis',
      );
    } else if (t == 'payment' || t == 'payment_submitted') {
      return _TypeStyle(
        icon: Icons.account_balance_wallet_rounded,
        color: AppColors.success,
        bgColor: AppColors.successLight,
        label: t == 'payment_submitted' ? 'Bukti Pembayaran' : 'Pembayaran Dikonfirmasi',
      );
    } else if (t == 'payment_rejected') {
      return _TypeStyle(
        icon: Icons.money_off_rounded,
        color: AppColors.danger,
        bgColor: AppColors.dangerLight,
        label: 'Pembayaran Ditolak',
      );
    } else if (t == 'rating') {
      return _TypeStyle(
        icon: Icons.star_rounded,
        color: AppColors.warning,
        bgColor: AppColors.warningLight,
        label: 'Rating & Ulasan',
      );
    } else if (t == 'cancellation' || t == 'cancelled' || t == 'cancel') {
      return _TypeStyle(
        icon: Icons.cancel_rounded,
        color: AppColors.danger,
        bgColor: AppColors.dangerLight,
        label: 'Pembatalan',
      );
    } else if (t == 'reschedule' || t == 'rescheduled') {
      return _TypeStyle(
        icon: Icons.edit_calendar_rounded,
        color: Colors.deepPurple,
        bgColor: const Color(0xFFF3E8FF),
        label: 'Perubahan Jadwal',
      );
    } else if (t == 'reminder' || t == 'schedule_reminder') {
      return _TypeStyle(
        icon: Icons.alarm_rounded,
        color: const Color(0xFFC2410C),
        bgColor: const Color(0xFFFFEDD5),
        label: 'Pengingat Tugas',
      );
    } else {
      return _TypeStyle(
        icon: widget.isTechnician
            ? Icons.engineering_rounded
            : Icons.notifications_rounded,
        color: AppColors.info,
        bgColor: AppColors.infoLight,
        label: 'Informasi',
      );
    }
  }

  String _formatTimeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';
    final difference = DateTime.now().difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Baru saja';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} mnt lalu';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} jam lalu';
    } else if (difference.inDays == 1) {
      return 'Kemarin';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} hari lalu';
    } else {
      return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
    }
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final d = dateTime;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredNotifications;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isTechnician ? 'Notifikasi Teknisi' : 'Notifikasi'),
        actions: [
          if (unreadCount > 0)
            IconButton(
              tooltip: 'Tandai semua dibaca',
              onPressed: markAllAsRead,
              icon: const Icon(Icons.done_all_rounded, color: AppColors.primary),
            ),
          PopupMenuButton<String>(
            tooltip: 'Opsi Notifikasi',
            onSelected: (value) {
              if (value == 'mark_all') {
                markAllAsRead();
              } else if (value == 'clear_read') {
                clearReadNotifications();
              } else if (value == 'refresh') {
                loadNotifications();
              }
            },
            itemBuilder: (context) => [
              if (unreadCount > 0)
                const PopupMenuItem(
                  value: 'mark_all',
                  child: Row(
                    children: [
                      Icon(Icons.done_all_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Tandai semua dibaca'),
                    ],
                  ),
                ),
              if (readCount > 0)
                const PopupMenuItem(
                  value: 'clear_read',
                  child: Row(
                    children: [
                      Icon(Icons.cleaning_services_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Bersihkan yang sudah dibaca'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Muat ulang'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip(
                  label: 'Semua',
                  count: notifications.length,
                  filterKey: 'all',
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Belum Dibaca',
                  count: unreadCount,
                  filterKey: 'unread',
                  color: AppColors.danger,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Pesanan',
                  count: notifications
                      .where((n) =>
                          n.type?.toLowerCase() == 'booking' ||
                          n.type?.toLowerCase() == 'order' ||
                          n.type?.toLowerCase() == 'reschedule' ||
                          n.type?.toLowerCase() == 'cancellation' ||
                          n.type?.toLowerCase() == 'cancelled')
                      .length,
                  filterKey: 'booking',
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Pembayaran',
                  count: notifications
                      .where((n) => n.type?.toLowerCase() == 'payment')
                      .length,
                  filterKey: 'payment',
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  label: 'Rating',
                  count: notifications
                      .where((n) => n.type?.toLowerCase() == 'rating')
                      .length,
                  filterKey: 'rating',
                  color: AppColors.warning,
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),

          // Content
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: loadNotifications,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final notif = list[index];
                            final styleInfo = _getTypeStyle(notif.type);

                            return Dismissible(
                              key: ValueKey(notif.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.danger,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (direction) {
                                deleteNotification(notif);
                              },
                              child: Card(
                                elevation: notif.isRead ? 0.5 : 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: notif.isRead
                                        ? AppColors.border
                                        : AppColors.primary.withOpacity(0.3),
                                    width: notif.isRead ? 1 : 1.5,
                                  ),
                                ),
                                color: notif.isRead
                                    ? Colors.white
                                    : AppColors.primaryLight.withOpacity(0.4),
                                margin: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  onTap: () => showNotificationDetail(notif),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Icon
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: styleInfo.bgColor,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            styleInfo.icon,
                                            color: styleInfo.color,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 12),

                                        // Text Content
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      notif.title,
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: notif.isRead
                                                            ? FontWeight.w600
                                                            : FontWeight.bold,
                                                        color: AppColors.textPrimary,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  if (!notif.isRead)
                                                    Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration: const BoxDecoration(
                                                        color: AppColors.danger,
                                                        shape: BoxShape.circle,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                notif.message,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: notif.isRead
                                                      ? AppColors.textSecondary
                                                      : AppColors.textPrimary,
                                                  height: 1.3,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: styleInfo.bgColor,
                                                      borderRadius:
                                                          BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      styleInfo.label,
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: styleInfo.color,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    _formatTimeAgo(notif.createdAt),
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
    required String filterKey,
    Color? color,
  }) {
    final isSelected = activeFilter == filterKey;
    final primaryColor = color ?? AppColors.primary;

    return ChoiceChip(
      label: Text(
        '$label ($count)',
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppColors.textSecondary,
        ),
      ),
      selected: isSelected,
      selectedColor: primaryColor,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? primaryColor : AppColors.border,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            activeFilter = filterKey;
          });
        }
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                activeFilter == 'unread'
                    ? Icons.mark_email_read_outlined
                    : Icons.notifications_off_outlined,
                size: 50,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              activeFilter == 'unread'
                  ? 'Semua Notifikasi Sudah Dibaca'
                  : 'Belum Ada Notifikasi',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              activeFilter == 'unread'
                  ? 'Tidak ada notifikasi baru yang belum dibaca.'
                  : 'Notifikasi penugasan servis dan aktivitas lainnya akan muncul di sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (activeFilter != 'all') ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    activeFilter = 'all';
                  });
                },
                child: const Text('Tampilkan Semua'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TypeStyle {
  final IconData icon;
  final Color color;
  final Color bgColor;
  final String label;

  _TypeStyle({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.label,
  });
}
