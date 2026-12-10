import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/invoice.dart';
import '../models/service_item.dart';
import '../models/technician.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_section_header.dart';
import '../widgets/app_stat_card.dart';
import '../widgets/booking_card.dart';
import 'welcome_screen.dart';
import 'notification_page.dart';
import 'tax_remittance_screen.dart';

class AdminDashboard extends StatefulWidget {
  final User initialUser;

  const AdminDashboard({super.key, required this.initialUser});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late User _user;
  List<Booking> _bookings = [];
  List<Invoice> _invoices = [];
  List<ServiceItem> _services = [];
  List<Technician> _technicians = [];
  bool _isLoading = true;
  int _unreadNotificationCount = 0;
  StreamSubscription<dynamic>? _notifSub;

  @override
  void initState() {
    super.initState();
    _user = widget.initialUser;
    _loadData();
    _loadNotificationCount();
    NotificationService.syncFcmToken();
    _notifSub = NotificationService.onNotificationReceived.listen((_) {
      _loadNotificationCount();
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  Future<void> _loadNotificationCount() async {
    try {
      final count = await ApiService.getUnreadNotificationCount();
      if (!mounted) return;
      setState(() => _unreadNotificationCount = count);
    } catch (_) {}
  }

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationPage(isTechnician: false),
      ),
    );
    if (!mounted) return;
    await _loadNotificationCount();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.getProfile(),
        ApiService.getBookings(),
        ApiService.getInvoices(),
        ApiService.getServices().catchError((_) => <ServiceItem>[]),
        ApiService.getTechnicians().catchError((_) => <Technician>[]),
      ]);

      if (!mounted) return;

      setState(() {
        _user = results[0] as User;
        _bookings = results[1] as List<Booking>;
        _invoices = results[2] as List<Invoice>;
        _services = results[3] as List<ServiceItem>;
        _technicians = results[4] as List<Technician>;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.danger),
            SizedBox(width: 10),
            Text('Konfirmasi Keluar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun Jasaku?',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        _bookings.where((booking) => booking.status == 'pending').length;
    final inProgress = _bookings
        .where((b) => b.status == 'in_progress' || b.status == 'en_route')
        .length;
    final completed =
        _bookings.where((booking) => booking.status == 'completed').length;
    final unpaid =
        _invoices.where((invoice) => invoice.status != 'paid').length;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 16,
        title: const JasakuBrandLogo(suffix: 'Admin'),
        actions: [
          const ThemeToggleButton(),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: 'Notifikasi',
                onPressed: _openNotifications,
                icon: const Icon(Icons.notifications_outlined, size: 22),
              ),
              if (_unreadNotificationCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      _unreadNotificationCount > 99 ? '99+' : '$_unreadNotificationCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Perbarui Data',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 22),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(AppColors.primary),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppColors.primary,
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                children: [
                  // Overview Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderOf(context), width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Administrator: ${_user.name}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimaryOf(context),
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                'Mobile Admin',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brandBlue(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Ringkasan operasional servis AC & Gadget JASAKU. Selaras dengan KPI Dashboard Web.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondaryOf(context),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Capped 2-Column KPI Grid (selaras Web Admin Dashboard)
                  Builder(
                    builder: (context) {
                      final now = DateTime.now();
                      final todayBookings = _bookings.where((b) {
                        final d = b.scheduledDate;
                        return d != null &&
                            d.year == now.year &&
                            d.month == now.month &&
                            d.day == now.day;
                      }).length;
                      final cancelled = _bookings
                          .where((b) => b.status == 'cancelled')
                          .length;
                      final totalRevenue = _invoices
                          .where((inv) => inv.isPaid)
                          .fold<double>(0.0, (sum, inv) => sum + inv.total);
                      final availableTechs = _technicians
                          .where((t) => t.status.toLowerCase() == 'available')
                          .length;

                      return GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.35,
                        children: [
                          AppStatCard(
                            label: 'Total Booking',
                            value: _bookings.length.toString(),
                            icon: Icons.receipt_long_rounded,
                            accentColor: AppColors.primary,
                          ),
                          AppStatCard(
                            label: 'Total Pendapatan',
                            value: formatRupiah(totalRevenue),
                            icon: Icons.account_balance_wallet_rounded,
                            accentColor: AppColors.success,
                          ),
                          AppStatCard(
                            label: 'Pesanan Hari Ini',
                            value: todayBookings.toString(),
                            icon: Icons.today_rounded,
                            accentColor: AppColors.info,
                          ),
                          AppStatCard(
                            label: 'Menunggu',
                            value: pending.toString(),
                            icon: Icons.pending_actions_rounded,
                            accentColor: AppColors.warning,
                          ),
                          AppStatCard(
                            label: 'Dalam Proses',
                            value: inProgress.toString(),
                            icon: Icons.engineering_rounded,
                            accentColor: AppColors.info,
                          ),
                          AppStatCard(
                            label: 'Selesai',
                            value: completed.toString(),
                            icon: Icons.check_circle_outline_rounded,
                            accentColor: AppColors.success,
                          ),
                          AppStatCard(
                            label: 'Dibatalkan',
                            value: cancelled.toString(),
                            icon: Icons.cancel_outlined,
                            accentColor: AppColors.danger,
                          ),
                          AppStatCard(
                            label: 'Teknisi Siap',
                            value: '$availableTechs/${_technicians.length}',
                            icon: Icons.people_outline_rounded,
                            accentColor: AppColors.primary,
                          ),
                          AppStatCard(
                            label: 'Total Layanan',
                            value: _services.length.toString(),
                            icon: Icons.home_repair_service_outlined,
                            accentColor: AppColors.primaryAccent,
                          ),
                          AppStatCard(
                            label: 'Belum Bayar',
                            value: unpaid.toString(),
                            icon: Icons.warning_amber_rounded,
                            accentColor: AppColors.danger,
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const TaxRemittanceScreen(isAdmin: true),
                          ),
                        );
                      },
                      icon: const Icon(Icons.account_balance_rounded, size: 18),
                      label: const Text('Verifikasi Setoran PPN'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Recent Bookings Feed
                  AppSectionHeader(
                    title: 'Aktivitas Booking Terbaru',
                    count: _bookings.length,
                  ),
                  if (_bookings.isEmpty)
                    const AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Belum Ada Booking',
                      description:
                          'Aktivitas pesanan servis AC pelanggan akan muncul di sini secara langsung.',
                    )
                  else
                    ..._bookings.take(8).map((b) => BookingCard(booking: b)),
                ],
              ),
            ),
    );
  }
}
