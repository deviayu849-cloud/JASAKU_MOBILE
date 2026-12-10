import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_status_badge.dart';
import 'account_security_screens.dart';
import 'booking_detail_screen.dart';
import 'edit_profile_screen.dart';
import 'welcome_screen.dart';
import 'earnings_screen.dart';
import 'reviews_screen.dart';
import 'notification_page.dart';
import 'tax_remittance_screen.dart';
import '../models/app_notification.dart';

class TechnicianDashboard extends StatefulWidget {
  final User initialUser;

  const TechnicianDashboard({super.key, required this.initialUser});

  @override
  State<TechnicianDashboard> createState() => _TechnicianDashboardState();
}


class _TechnicianDashboardState extends State<TechnicianDashboard> {
  int _selectedIndex = 0;
  int _activeTabFilter = 0;
  int _unreadNotificationCount = 0;

  String _historyFilter = 'semua';

  late User _user;
  List<Booking> _bookings = [];
  bool _isLoading = true;
  StreamSubscription<dynamic>? _notifSub;

  String _translateStatus(String status) {
    final lower = status.toLowerCase().trim();

    if (lower.contains('tersedia') ||
        (lower.contains('aktif') && !lower.contains('tidak'))) {
      return 'available';
    } else if (lower.contains('sibuk')) {
      return 'busy';
    } else if (lower.contains('tidak aktif') ||
        lower.contains('offline')) {
      return 'offline';
    }

    return lower.isEmpty ? 'available' : lower;
  }

  @override
  void initState() {
    super.initState();

    // Inisialisasi user dari data login
    _user = widget.initialUser;

    // Ambil data terbaru dari server & pastikan FCM token tersinkron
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



  Future<void> _loadData() async {
    debugPrint('TECHNICIAN DASHBOARD: Mulai memuat data');

    setState(() => _isLoading = true);

    try {
      debugPrint('Mengambil profil dan booking...');

      final results = await Future.wait([
        ApiService.getProfile(),
        ApiService.getBookings(),
      ]);

      debugPrint('Profil dan booking berhasil diambil');

      if (!mounted) return;

      setState(() {
        _user = results[0] as User;
        _bookings = results[1] as List<Booking>;
        _isLoading = false;
      });

      _loadNotificationCount();

      debugPrint('TECHNICIAN DASHBOARD: Selesai');
    } catch (e, stackTrace) {
      debugPrint('ERROR TECHNICIAN DASHBOARD: $e');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }


  // HANYA SATU FUNGSI UNTUK MENGHITUNG NOTIFIKASI
  Future<void> _loadNotificationCount() async {
    try {
      final count = await ApiService.getUnreadNotificationCount();

      if (!mounted) return;

      setState(() {
        _unreadNotificationCount = count;
      });
    } catch (e) {
      debugPrint('Gagal mengambil notifikasi: $e');
    }
  }

  // MEMBUKA HALAMAN NOTIFIKASI TEKNISI
  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationPage(
          isTechnician: true,
        ),
      ),
    );

    if (!mounted) return;

    await _loadNotificationCount();
  }

  // LANJUTKAN DENGAN FUNGSI _logout() YANG SUDAH ADA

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

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
    );
  }

  bool _isTogglingStatus = false;

  Future<void> _toggleAvailability(bool isOnline) async {
    if (_isTogglingStatus) return;
    setState(() => _isTogglingStatus = true);

    final targetStatus = isOnline ? 'available' : 'inactive';
    try {
      final updatedUser = await ApiService.updateTechnicianStatus(targetStatus);
      if (!mounted) return;
      setState(() {
        _user = updatedUser;
        _isTogglingStatus = false;
      });
      _showSuccess(isOnline
          ? 'Status aktif: Anda siap menerima pesanan servis!'
          : 'Status libur: Anda tidak menerima pesanan servis hari ini.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingStatus = false);
      _showError('Gagal mengubah status: ${e.toString()}');
    }
  }

  double get _averageRating {
    final rated = _bookings.where((b) => b.hasRating).toList();
    if (rated.isEmpty) return 0.0;
    final sum = rated.fold<double>(
      0.0,
      (acc, b) => acc + (double.tryParse('${b.rating?['rating'] ?? 0}') ?? 0),
    );
    return sum / rated.length;
  }

  void _openReviews() {
    final rated = _bookings.where((b) => b.hasRating).toList();
    final breakdown = <int, int>{5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    final reviewsList = <Map<String, dynamic>>[];

    for (final b in rated) {
      final score = (double.tryParse('${b.rating?['rating'] ?? 0}') ?? 0).round().clamp(1, 5);
      breakdown[score] = (breakdown[score] ?? 0) + 1;
      reviewsList.add({
        'customer_name': b.customer?['name']?.toString() ?? 'Pelanggan',
        'service_name': b.service?.name ?? 'Layanan Servis',
        'rating': score,
        'review': b.rating?['review']?.toString() ?? '',
        'created_at': b.rating?['created_at']?.toString() ?? '',
      });
    }

    final avg = _averageRating;
    final satisfaction = avg >= 4.5
        ? 'Sangat Baik'
        : avg >= 3.5
            ? 'Baik'
            : avg > 0
                ? 'Cukup'
                : 'Belum Ada Ulasan';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewsScreen(
          averageRating: avg,
          totalReviews: rated.length,
          customerSatisfaction: satisfaction,
          ratingBreakdown: breakdown,
          reviewsList: reviewsList,
        ),
      ),
    );
  }

  Future<void> _navigateToEditProfile() async {
    final updatedUser = await Navigator.push<User>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(user: _user),
      ),
    );

    if (updatedUser != null) {
      setState(() {
        _user = updatedUser;
      });
      _showSuccess('Profil teknisi berhasil diperbarui.');
    }
  }

  Widget _webDrawerItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final activeColor = AppColors.brandBlue(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive
                  ? AppColors.primary.withValues(alpha: 0.25)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive
                    ? activeColor
                    : AppColors.textSecondaryOf(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? activeColor
                        : AppColors.textSecondaryOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homePage(),
      _incomingOrdersPage(),
      _historyPage(),
      _profilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      drawer: Builder(builder: (context) {
        return Drawer(
          width: MediaQuery.of(context).size.width * 0.78,
          backgroundColor: AppColors.surfaceOf(context),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── HEADER: Logo JASAKU + Tombol Tema (persis Web) ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      const Expanded(child: JasakuBrandLogo()),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border:
                              Border.all(color: AppColors.borderOf(context)),
                        ),
                        child: const Center(child: ThemeToggleButton()),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),

                // ── MENU SIDEBAR TEKNISI PERSIS WEB ──
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    children: [
                      _webDrawerItem(
                        context: context,
                        icon: Icons.speed_rounded,
                        label: 'Dashboard',
                        isActive: _selectedIndex == 0,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 0);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
                        child: Text(
                          'PEKERJAAN SAYA',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.event_available_rounded,
                        label: 'Pesanan Masuk',
                        isActive: _selectedIndex == 1,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 1);
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.format_list_bulleted_rounded,
                        label: 'Tugas Saya',
                        isActive: _selectedIndex == 2,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 2);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 6),
                        child: Text(
                          'AKUN SAYA',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.account_circle_outlined,
                        label: 'Profil',
                        isActive: _selectedIndex == 3,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 3);
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Penghasilan',
                        isActive: false,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  EarningsScreen(bookings: _bookings),
                            ),
                          );
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.send_rounded,
                        label: 'Setoran PPN',
                        isActive: false,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TaxRemittanceScreen(),
                            ),
                          );
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.star_half_rounded,
                        label: 'Rating & Review',
                        isActive: false,
                        onTap: () {
                          Navigator.pop(context);
                          _openReviews();
                        },
                      ),
                    ],
                  ),
                ),

                // ── FOOTER ──
                Divider(height: 1, color: AppColors.borderOf(context)),
                ListTile(
                  leading: const Icon(Icons.logout_rounded,
                      color: AppColors.danger, size: 20),
                  title: const Text(
                    'Keluar',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _logout();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Center(
                    child: Text(
                      'JASAKU © 2026',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: [
          // Tombol Notifikasi (persis Web)
          IconButton(
            tooltip: 'Notifikasi',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            onPressed: _openNotifications,
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    size: 19,
                  ),
                  if (_unreadNotificationCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _unreadNotificationCount > 99
                              ? '99+'
                              : '$_unreadNotificationCount',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Dropdown Profil Pill (persis Web: Avatar + Nama + Badge Teknisi)
          PopupMenuButton<String>(
            tooltip: 'Menu Akun',
            offset: const Offset(0, 46),
            color: AppColors.cardOf(context),
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: AppColors.borderOf(context)),
            ),
            onSelected: (value) async {
              switch (value) {
                case 'dashboard':
                  setState(() => _selectedIndex = 0);
                  break;
                case 'edit_profile':
                  await _navigateToEditProfile();
                  break;
                case 'edit_email':
                  final updated = await Navigator.push<User>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeEmailScreen(user: _user),
                    ),
                  );
                  if (updated != null && mounted) {
                    setState(() => _user = updated);
                  }
                  break;
                case 'edit_password':
                  await Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangePasswordScreen(email: _user.email),
                    ),
                  );
                  break;
                case 'logout':
                  await _logout();
                  break;
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem<String>(
                enabled: false,
                height: 36,
                child: Text(
                  _user.email,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMutedOf(ctx),
                  ),
                ),
              ),
              const PopupMenuDivider(height: 1),
              PopupMenuItem<String>(
                value: 'dashboard',
                child: Row(
                  children: [
                    Icon(Icons.speed_rounded,
                        size: 18, color: AppColors.textSecondaryOf(ctx)),
                    const SizedBox(width: 10),
                    Text('Dashboard',
                        style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimaryOf(ctx))),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'edit_profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded,
                        size: 18, color: AppColors.textSecondaryOf(ctx)),
                    const SizedBox(width: 10),
                    Text('Edit Profil',
                        style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimaryOf(ctx))),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'edit_email',
                child: Row(
                  children: [
                    Icon(Icons.mail_outline_rounded,
                        size: 18, color: AppColors.textSecondaryOf(ctx)),
                    const SizedBox(width: 10),
                    Text('Ubah Email',
                        style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimaryOf(ctx))),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'edit_password',
                child: Row(
                  children: [
                    Icon(Icons.vpn_key_outlined,
                        size: 18, color: AppColors.textSecondaryOf(ctx)),
                    const SizedBox(width: 10),
                    Text('Ubah Password',
                        style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textPrimaryOf(ctx))),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded,
                        size: 18, color: AppColors.danger),
                    SizedBox(width: 10),
                    Text('Logout',
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger)),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _user.name.isNotEmpty
                          ? _user.name[0].toUpperCase()
                          : 'T',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 60),
                    child: Text(
                      _user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text(
                      'Teknisi',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 10),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(AppColors.primary),
        ),
      )
          : pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Pesanan Masuk',
          ),
          NavigationDestination(
            icon: Icon(Icons.format_list_bulleted_outlined),
            selectedIcon: Icon(Icons.format_list_bulleted_rounded),
            label: 'Tugas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  // --- BERANDA DASHBOARD ---
  Widget _homePage() {
    final totalBooking = _bookings.length;
    final activeBookings = _bookings.where((b) => b.isActive).toList();
    final completedBookings = _bookings.where((b) => b.isCompleted).toList();
    final upcomingBookings = _bookings
        .where((b) =>
            (b.status == 'pending' || b.status == 'confirmed') &&
            (b.scheduledDate == null ||
                b.scheduledDate!.isAfter(DateTime.now())))
        .toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. HEADER: Halo, {nama} (persis Web Dashboard Teknisi)
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.speed_rounded,
                  color: AppColors.blue400,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, ${_user.name}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Ringkasan pekerjaan dan jadwal servis Anda.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. STATISTIK 4 KARTU (persis Web: Total Pesanan, Pesanan Aktif, Pesanan Selesai, Rating Rata-rata)
          Row(
            children: [
              Expanded(
                child: _techStatBox(
                  label: 'Total Pesanan',
                  value: '$totalBooking',
                  valueColor: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _techStatBox(
                  label: 'Pesanan Aktif',
                  value: '${activeBookings.length}',
                  valueColor: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _techStatBox(
                  label: 'Pesanan Selesai',
                  value: '${completedBookings.length}',
                  valueColor: AppColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _techRatingBox(rating: _averageRating),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2b. RINGKASAN PENDAPATAN ANDA (Mingguan • Bulanan • Tahunan, persis Web)
          _incomePeriodSummaryCard(completedBookings),
          const SizedBox(height: 16),

          // 3. TOMBOL AKSI CEPAT (persis Web: Lihat Pesanan, Tugas Saya, Profil)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => setState(() => _selectedIndex = 1),
                icon: const Icon(Icons.event_available_rounded, size: 16),
                label: const Text('Lihat Pesanan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _selectedIndex = 2),
                icon: const Icon(Icons.format_list_bulleted_rounded, size: 16),
                label: const Text('Tugas Saya'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.brandBlue(context),
                  backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _selectedIndex = 3),
                icon: const Icon(Icons.person_outline_rounded, size: 16),
                label: const Text('Profil'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondaryOf(context),
                  side: BorderSide(color: AppColors.borderOf(context)),
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 4. CARD PESANAN AKTIF
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pesanan Aktif',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => setState(() => _selectedIndex = 1),
                        child: Text(
                          'Lihat semua',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandBlue(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (activeBookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Belum ada pesanan aktif.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < activeBookings.length; i++) ...[
                        _activeOrderWebRow(activeBookings[i]),
                        if (i < activeBookings.length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. CARD JADWAL MENDATANG
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Text(
                    'Jadwal Mendatang',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (upcomingBookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Belum ada jadwal mendatang.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < upcomingBookings.length; i++) ...[
                        _activeOrderWebRow(upcomingBookings[i]),
                        if (i < upcomingBookings.length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 6. CARD RIWAYAT PEKERJAAN SELESAI (responsif tanpa scroll samping)
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Text(
                    'Riwayat Pekerjaan Selesai',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (completedBookings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Belum ada riwayat pekerjaan selesai.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0;
                          i < completedBookings.take(10).length;
                          i++) ...[
                        _completedHistoryRow(completedBookings[i]),
                        if (i < completedBookings.take(10).length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _incomePeriodSummaryCard(List<Booking> completedBookings) {
    final now = DateTime.now();
    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    const monthsId = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    const shortMonths = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    double weeklyTotal = 0;
    int weeklyCount = 0;
    double monthlyTotal = 0;
    int monthlyCount = 0;
    double yearlyTotal = 0;
    int yearlyCount = 0;

    for (final b in completedBookings) {
      final amount = b.service?.price ?? b.totalPrice;
      final d = b.scheduledDate;
      if (d != null) {
        final dateOnly = DateTime(d.year, d.month, d.day);
        if (!dateOnly.isBefore(startOfWeek) && !dateOnly.isAfter(endOfWeek)) {
          weeklyTotal += amount;
          weeklyCount++;
        }
        if (d.year == now.year && d.month == now.month) {
          monthlyTotal += amount;
          monthlyCount++;
        }
        if (d.year == now.year) {
          yearlyTotal += amount;
          yearlyCount++;
        }
      }
    }

    final weekRange =
        '${startOfWeek.day.toString().padLeft(2, '0')} ${shortMonths[startOfWeek.month - 1]} - ${endOfWeek.day.toString().padLeft(2, '0')} ${shortMonths[endOfWeek.month - 1]} ${endOfWeek.year}';

    Widget periodBox({
      required String label,
      required String value,
      required String subtitle,
      required Color accentColor,
      required IconData icon,
    }) {
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accentColor, width: 3.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ),
                  Icon(icon, size: 17, color: accentColor),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMutedOf(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: AppColors.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ringkasan Pendapatan Anda',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Mingguan • Bulanan • Tahunan',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textMutedOf(context),
            ),
          ),
          const SizedBox(height: 14),
          periodBox(
            label: 'MINGGU INI',
            value: formatRupiah(weeklyTotal),
            subtitle: '$weeklyCount pekerjaan selesai • $weekRange',
            accentColor: const Color(0xFF06B6D4),
            icon: Icons.date_range_rounded,
          ),
          const SizedBox(height: 10),
          periodBox(
            label: 'BULAN INI',
            value: formatRupiah(monthlyTotal),
            subtitle:
                '$monthlyCount pekerjaan selesai • ${monthsId[now.month - 1]} ${now.year}',
            accentColor: AppColors.primary,
            icon: Icons.calendar_month_rounded,
          ),
          const SizedBox(height: 10),
          periodBox(
            label: 'TAHUN INI',
            value: formatRupiah(yearlyTotal),
            subtitle: '$yearlyCount pekerjaan selesai • Tahun ${now.year}',
            accentColor: AppColors.success,
            icon: Icons.bar_chart_rounded,
          ),
        ],
      ),
    );
  }

  Widget _techStatBox({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _techRatingBox({required double rating}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rating Rata-rata',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.star_rounded,
                  color: Color(0xFFF59E0B), size: 24),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _activeOrderWebRow(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.service?.name ?? 'Layanan Servis',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customerName,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatDate(booking.scheduledDate),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) => BookingDetailScreen(booking: booking),
                ),
              );
              if (result == true) {
                _loadData();
              }
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.brandBlue(context),
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Detail', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _completedHistoryRow(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final price = booking.service?.price ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  booking.service?.name ?? 'Layanan Servis',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(price),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$customerName  •  ${formatDate(booking.scheduledDate)}',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }

  void _showTechBookingDetailSheet(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final customerPhone = booking.customer?['phone']?.toString() ?? '-';
    final location = booking.serviceLocation.isNotEmpty
        ? booking.serviceLocation
        : (booking.customer?['address']?.toString() ?? '-');

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderOf(sheetCtx),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      booking.service?.name ?? 'Detail Pesanan #${booking.id}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(sheetCtx),
                      ),
                    ),
                  ),
                  AppStatusBadge(status: booking.status),
                ],
              ),
              const SizedBox(height: 14),
              _infoRow(Icons.person_outline, 'Pelanggan: $customerName'),
              if (customerPhone != '-')
                _infoRow(Icons.phone_outlined, 'Telepon: $customerPhone'),
              _infoRow(Icons.calendar_today_outlined,
                  'Jadwal: ${formatDate(booking.scheduledDate)}'),
              _infoRow(Icons.location_on_outlined, 'Lokasi: $location'),
              if (booking.notes.isNotEmpty)
                _infoRow(Icons.notes_rounded, 'Catatan: ${booking.notes}'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        setState(() => _selectedIndex = 1);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Kelola di Pesanan Masuk'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- HALAMAN PESANAN MASUK (persis Web) ---
  Widget _incomingOrdersPage() {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // Header: Pesanan Masuk
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  size: 20,
                  color: AppColors.blue400,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pesanan Masuk',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Pesanan servis yang ditugaskan kepada Anda.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_bookings.isEmpty)
            const AppEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Belum Ada Pesanan',
              description:
                  'Pesanan masuk dari pelanggan akan tampil di sini saat ada order baru.',
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _bookings.length; i++) ...[
                    _incomingOrderWebRow(_bookings[i]),
                    if (i < _bookings.length - 1)
                      Divider(height: 1, color: AppColors.borderOf(context)),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _incomingOrderWebRow(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final customerPhone = booking.customer?['phone']?.toString() ?? '';
    final price = booking.service?.price ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: #ID + Layanan + Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '#${booking.id}  ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMutedOf(context),
                ),
              ),
              Expanded(
                child: Text(
                  booking.service?.name ?? 'Layanan Servis',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 6),

          // Baris 2: Harga • Pelanggan (Telepon)
          Text(
            '${formatRupiah(price)}  •  $customerName${customerPhone.isNotEmpty ? ' ($customerPhone)' : ''}',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondaryOf(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),

          // Baris 3: Jadwal + Tombol Detail
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: AppColors.textMutedOf(context),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  formatDate(booking.scheduledDate),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          BookingDetailScreen(booking: booking),
                    ),
                  );
                  if (result == true) {
                    _loadData();
                  }
                },
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  foregroundColor: AppColors.brandBlue(context),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Detail', style: TextStyle(fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _incomingOrderCard(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final customerPhone = booking.customer?['phone']?.toString() ?? '-';
    final customerAddress =
        booking.customer?['address']?.toString() ?? 'Alamat belum tersedia';
    final location = booking.serviceLocation.isNotEmpty
        ? booking.serviceLocation
        : customerAddress;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Judul Servis & Status Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.home_repair_service_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.service?.name ?? 'Layanan Servis',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Booking #${booking.id}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                AppStatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 12),

            // Jadwal Pelaksanaan Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Jadwal: ${formatDate(booking.scheduledDate)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Detail Customer & Lokasi
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF0F0F0)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person_outline_rounded,
                          size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          customerName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (customerPhone != '-')
                        Text(
                          customerPhone,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          location,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (booking.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes_rounded,
                            size: 15, color: AppColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            booking.notes,
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Tombol Tindakan
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  final result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BookingDetailScreen(booking: booking),
                    ),
                  );

                  if (result == true) {
                    _loadData();
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: const Text(
                  'Buka Detail & Mulai Pengerjaan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HALAMAN TUGAS SAYA (persis Web /technician/tasks) ---
  Widget _historyPage() {
    final now = DateTime.now();
    final tasks = _bookings.where((b) {
      final s = b.status.toLowerCase().trim();
      return s == 'confirmed' || s == 'in_progress';
    }).toList()
      ..sort((a, b) {
        final da = a.scheduledDate ?? DateTime(2100);
        final db = b.scheduledDate ?? DateTime(2100);
        return da.compareTo(db);
      });

    final pendingTasks = _bookings
        .where((b) => b.status.toLowerCase().trim() == 'confirmed')
        .length;
    final inProgressTasks = _bookings
        .where((b) => b.status.toLowerCase().trim() == 'in_progress')
        .length;
    final completedToday = _bookings.where((b) {
      if (!b.isCompleted) return false;
      final d = b.scheduledDate;
      return d != null &&
          d.year == now.year &&
          d.month == now.month &&
          d.day == now.day;
    }).length;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // Header: Tugas Saya
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.format_list_bulleted_rounded,
                  size: 20,
                  color: AppColors.blue400,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tugas Saya',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Daftar pekerjaan yang perlu Anda tangani.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 3 Stat Cards (Menunggu dikerjakan, Sedang dikerjakan, Selesai hari ini)
          Row(
            children: [
              Expanded(
                child: _techStatBox(
                  label: 'Menunggu dikerjakan',
                  value: '$pendingTasks',
                  valueColor: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _techStatBox(
                  label: 'Sedang dikerjakan',
                  value: '$inProgressTasks',
                  valueColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _techStatBox(
                  label: 'Selesai hari ini',
                  value: '$completedToday',
                  valueColor: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Card Daftar Tugas (responsif tanpa scroll samping)
          if (tasks.isEmpty)
            const AppEmptyState(
              icon: Icons.task_alt_rounded,
              title: 'Tidak Ada Tugas Aktif',
              description:
                  'Semua pekerjaan yang dikonfirmasi atau sedang dikerjakan akan tampil di sini.',
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < tasks.length; i++) ...[
                    _incomingOrderWebRow(tasks[i]),
                    if (i < tasks.length - 1)
                      Divider(height: 1, color: AppColors.borderOf(context)),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _historyFilterChip(String label, String value) {
    final isSelected = _historyFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        fontSize: 12,
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() => _historyFilter = value);
        }
      },
    );
  }

  Widget _historyDetailCard(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final customerPhone = booking.customer?['phone']?.toString() ?? '-';
    final customerAddress =
        booking.customer?['address']?.toString() ?? 'Alamat belum tersedia';
    final location = booking.serviceLocation.isNotEmpty
        ? booking.serviceLocation
        : customerAddress;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatDate(booking.scheduledDate),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                AppStatusBadge(status: booking.status),
              ],
            ),
            const Divider(height: 18, thickness: 0.8),
            Text(
              booking.service?.name ?? 'Layanan Servis',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            _infoRow(
              Icons.person_outline,
              'Pelanggan: $customerName${customerPhone != '-' ? ' ($customerPhone)' : ''}',
            ),
            _infoRow(Icons.location_on_outlined, 'Lokasi: $location'),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookingDetailScreen(booking: booking),
                      ),
                    );

                    if (result == true) {
                      _loadData();
                    }
                  },
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                  label: const Text('Lihat Detail', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primaryLight),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- HALAMAN PROFIL TEKNISI ---
  Widget _profilePage() {
    final completedBookings = _bookings.where((b) => b.isCompleted).length;
    final ratedCount = _bookings.where((b) => b.hasRating).length;
    final hostBase = AppConfig.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    final photoUrl = _user.photoUrl.isEmpty
        ? ''
        : (_user.photoUrl.startsWith('http')
            ? _user.photoUrl
            : '$hostBase/storage/${_user.photoUrl}');

    Widget profileRow(String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 118,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. HEADER: Profil Teknisi (persis Web)
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.account_box_outlined,
                  size: 20,
                  color: AppColors.blue400,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profil Teknisi',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                        letterSpacing: -0.4,
                      ),
                    ),
                    Text(
                      'Informasi profil dan ringkasan pekerjaan Anda.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. KARTU AVATAR + NAMA + SPESIALISASI + TOMBOL EDIT PROFIL (persis Web)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  backgroundImage:
                      photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty
                      ? Text(
                          _user.name.isNotEmpty
                              ? _user.name.substring(0, 1).toUpperCase()
                              : 'T',
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 14),
                Text(
                  _user.name,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  _user.specialization.isEmpty
                      ? 'Teknisi'
                      : _user.specialization,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _navigateToEditProfile,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit Profil'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. 3 KARTU RINGKASAN (Pekerjaan selesai, Rating rata-rata, Jumlah ulasan)
          Row(
            children: [
              Expanded(
                child: _techStatBox(
                  label: 'Pekerjaan selesai',
                  value: '$completedBookings',
                  valueColor: AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rating rata-rata',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondaryOf(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: Color(0xFFF59E0B), size: 22),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              _averageRating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFF59E0B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _techStatBox(
                  label: 'Jumlah ulasan',
                  value: '$ratedCount',
                  valueColor: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 4. CARD INFORMASI PROFIL (persis Web)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi Profil',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderOf(context)),
                const SizedBox(height: 8),
                profileRow('Nama', _user.name),
                profileRow('Email', _user.email),
                profileRow(
                  'Nomor telepon',
                  _user.phone.isEmpty ? '-' : _user.phone,
                ),
                profileRow(
                  'Spesialisasi',
                  _user.specialization.isEmpty ? '-' : _user.specialization,
                ),
                profileRow('Pengalaman', '${_user.yearsExperience} tahun'),
                profileRow(
                  'Tentang',
                  _user.description.isEmpty ? '-' : _user.description,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _profileMiniStat({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _openHelpSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.primary,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Bantuan Mitra Teknisi',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Bantuan operasional & pengaduan teknis',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(height: 1),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.chat_outlined, color: Colors.green, size: 20),
                ),
                title: const Text('WhatsApp Mitra Care',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('0812-3456-7890 (Layanan Cepat Mitra)',
                    style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Menghubungi Tim Operasional Mitra: 0812-3456-7890'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statWebCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMutedOf(context),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ratingWebCard({required double rating}) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RATING RATA-RATA',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.textMutedOf(context),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                ...List.generate(
                  5,
                  (index) => Icon(
                    index < rating.floor()
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 16,
                    color: Colors.amber,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.star_rounded, size: 22, color: Colors.amber),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${rating.toStringAsFixed(1)}/5.0',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondaryOf(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabFilterButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _activeTabFilter == index;

    return InkWell(
      onTap: () => setState(() => _activeTabFilter = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? AppColors.primary : Colors.grey[600],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppColors.primary : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _technicianBookingCard(Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final customerPhone = booking.customer?['phone']?.toString() ?? '-';
    final customerAddress =
        booking.customer?['address']?.toString() ?? 'Alamat belum tersedia';
    final location = booking.serviceLocation.isNotEmpty
        ? booking.serviceLocation
        : customerAddress;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    booking.service?.name ?? 'Layanan Servis',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                AppStatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 10),
            _infoRow(Icons.person_outline, 'Customer: $customerName'),
            if (customerPhone != '-')
              _infoRow(Icons.phone_outlined, 'Kontak: $customerPhone'),
            _infoRow(Icons.calendar_today_outlined,
                'Jadwal: ${formatDate(booking.scheduledDate)}'),
            _infoRow(Icons.location_on_outlined, location),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aksi Cepat',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          child: Row(
            children: [
              _quickCategoryItem(
                icon: Icons.assignment_turned_in_rounded,
                label: 'Pesanan',
                color: const Color(0xFF0284C7),
                bgColor: const Color(0xFFE0F2FE),
                onTap: () => setState(() => _selectedIndex = 1),
              ),
              const SizedBox(width: 16),
              _quickCategoryItem(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Komisi',
                color: const Color(0xFF059669),
                bgColor: const Color(0xFFD1FAE5),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EarningsScreen(bookings: _bookings),
                    ),
                  );
                },
              ),
              const SizedBox(width: 16),
              _quickCategoryItem(
                icon: Icons.star_rounded,
                label: 'Ulasan',
                color: const Color(0xFFD97706),
                bgColor: const Color(0xFFFEF3C7),
                onTap: _openReviews,
              ),
              const SizedBox(width: 16),
              _quickCategoryItem(
                icon: Icons.support_agent_rounded,
                label: 'Bantuan CS',
                color: const Color(0xFF0D9488),
                bgColor: const Color(0xFFCCFBF1),
                onTap: _openHelpSheet,
              ),
              const SizedBox(width: 16),
              _quickCategoryItem(
                icon: Icons.person_rounded,
                label: 'Profil',
                color: const Color(0xFF7C3AED),
                bgColor: const Color(0xFFEDE9FE),
                onTap: () => setState(() => _selectedIndex = 3),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quickCategoryItem({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.18)),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final current = TextEditingController();
    final password = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ganti Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: current,
              obscureText: true,
              decoration:
              const InputDecoration(labelText: 'Password Saat Ini'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password Baru (min 8 karakter)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (password.text.length < 8) {
                _showError('Password minimal 8 karakter.');
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Perbarui'),
          ),
        ],
      ),
    );

    if (saved != true) return;

    try {
      await ApiService.updatePassword(current.text, password.text);
      if (!mounted) return;
      _showSuccess('Password berhasil diperbarui.');
    } catch (e) {
      _showError(e.toString());
    }
  }

  Widget _drawerSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade500,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _drawerStatChip({
    required String label,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerServiceItem({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
    Color iconColor = AppColors.primary,
    Color iconBg = AppColors.primaryLight,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 11.5,
          color: AppColors.textSecondary,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textMuted),
    );
  }
}
