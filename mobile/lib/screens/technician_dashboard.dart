import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_status_badge.dart';
import 'booking_detail_screen.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'earnings_screen.dart';
import 'reviews_screen.dart';
import 'notification_page.dart';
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

    // Ambil data terbaru dari server
    _loadData();
    _loadNotificationCount();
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
      MaterialPageRoute(builder: (_) => const LoginScreen()),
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homePage(),
      _incomingOrdersPage(),
      _historyPage(),
      _profilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: Builder(builder: (context) {
        final totalBookings = _bookings.length;
        final completedBookings = _bookings.where((b) => b.isCompleted).length;
        final activeBookings = _bookings.where((b) => b.isActive).length;

        return Drawer(
          width: MediaQuery.of(context).size.width * 0.80,
          child: Column(
            children: [
              // ── HEADER: Info Teknisi ──────────────────────────
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 16,
                  bottom: 20,
                  left: 20,
                  right: 20,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white.withOpacity(0.25),
                          backgroundImage: (_user.photoUrl.isNotEmpty)
                              ? NetworkImage(_user.photoUrl.startsWith('http')
                                  ? _user.photoUrl
                                  : 'http://10.0.2.2:8000/storage/${_user.photoUrl}')
                                  as ImageProvider
                              : null,
                          child: _user.photoUrl.isEmpty
                              ? Text(
                                  _user.name.isNotEmpty
                                      ? _user.name[0].toUpperCase()
                                      : 'T',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _user.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _user.email,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.80),
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // ── Statistik ringkasan ──
                    Row(
                      children: [
                        _drawerStatChip(label: 'Total', value: totalBookings, color: Colors.white),
                        const SizedBox(width: 8),
                        _drawerStatChip(label: 'Selesai', value: completedBookings, color: Colors.greenAccent),
                        const SizedBox(width: 8),
                        _drawerStatChip(label: 'Aktif', value: activeBookings, color: Colors.orangeAccent),
                      ],
                    ),
                  ],
                ),
              ),

              // ── ISI MENU SAMPING ───────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    // Seksi: Tugas
                    _drawerSectionLabel('🛠️  Tugas & Pekerjaan'),
                    _drawerServiceItem(
                      icon: Icons.assignment_turned_in_rounded,
                      label: 'Pesanan Masuk',
                      subtitle: 'Daftar order servis aktif',
                      iconColor: const Color(0xFF0284C7),
                      iconBg: const Color(0xFFE0F2FE),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 1);
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.history_rounded,
                      label: 'Riwayat Pekerjaan',
                      subtitle: 'Pekerjaan selesai & dibatalkan',
                      iconColor: Colors.orange,
                      iconBg: Colors.orange.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
                      },
                    ),

                    const Divider(height: 20, indent: 16, endIndent: 16),

                    // Seksi: Finansial & Akun
                    _drawerSectionLabel('📋  Finansial & Akun'),
                    _drawerServiceItem(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Komisi & Penghasilan',
                      subtitle: 'Cek saldo dan rincian komisi',
                      iconColor: Colors.green,
                      iconBg: Colors.green.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EarningsScreen(bookings: _bookings),
                          ),
                        );
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.star_rounded,
                      label: 'Ulasan Pelanggan',
                      subtitle: 'Penilaian dan review servis',
                      iconColor: Colors.amber.shade700,
                      iconBg: Colors.amber.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReviewsScreen(
                              averageRating: 5.0,
                              totalReviews: 0,
                              customerSatisfaction: 'Sangat Baik',
                              ratingBreakdown: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
                              reviewsList: [],
                            ),
                          ),
                        );
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.person_rounded,
                      label: 'Profil Teknisi',
                      subtitle: 'Informasi akun & spesialisasi',
                      iconColor: Colors.indigo,
                      iconBg: Colors.indigo.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 3);
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.support_agent_rounded,
                      label: 'Pusat Bantuan CS',
                      subtitle: 'Bantuan admin via WhatsApp',
                      iconColor: Colors.teal,
                      iconBg: Colors.teal.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        _openHelpSheet();
                      },
                    ),
                  ],
                ),
              ),

              // ── FOOTER ─────────────────────────────────────
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
                title: const Text(
                  'Keluar',
                  style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _logout();
                },
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'JASAKU MITRA © 2026',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }),
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                Icons.engineering_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Portal Teknisi',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          // Tombol Refresh
          IconButton(
            tooltip: 'Perbarui Data',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),

          // Tombol Notifikasi
          IconButton(
            tooltip: 'Notifikasi',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: _openNotifications,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 23,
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

          // Tombol Logout
          IconButton(
            tooltip: 'Keluar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 21),
          ),

          const SizedBox(width: 8),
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
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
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
        .where((b) => b.status == 'pending' || b.status == 'confirmed')
        .toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // 1. HERO BANNER MODERN TEKNISI
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F172A), // Dark slate
                  Color(0xFF1E3A8A), // Deep navy
                  Color(0xFF2563EB), // Primary blue
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E3A8A).withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -25,
                  top: -25,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            child: const Icon(
                              Icons.engineering_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Halo, ${_user.name}',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Text('🛠️', style: TextStyle(fontSize: 14)),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _user.specialization.isEmpty
                                      ? 'Mitra Teknisi AC & Gadget'
                                      : _user.specialization,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.amber.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified, color: Colors.amber, size: 14),
                                SizedBox(width: 4),
                                Text(
                                  'Mitra',
                                  style: TextStyle(
                                    color: Colors.amber,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Pusat Kendali Pekerjaan & Jadwal',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pantau pesanan servis masuk, mulai pekerjaan, dan berikan layanan terbaik untuk pelanggan.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.85),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. KARTU STATUS KETERSEDIAAN / LIBUR TEKNISI
          Builder(
            builder: (context) {
              final isAvailable = _user.status.toLowerCase().trim() != 'inactive' &&
                  _user.status.toLowerCase().trim() != 'off';

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isAvailable ? const Color(0xFFF0FDF4) : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isAvailable ? Colors.green.shade300 : Colors.orange.shade300,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isAvailable ? Colors.green : Colors.orange).withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isAvailable ? Colors.green.shade100 : Colors.orange.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isAvailable ? Icons.check_circle_rounded : Icons.pause_circle_rounded,
                        color: isAvailable ? Colors.green.shade700 : Colors.orange.shade800,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAvailable ? 'Status: Siap Bertugas' : 'Status: Sedang Libur',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isAvailable ? Colors.green.shade800 : Colors.orange.shade900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAvailable
                                ? 'Menerima pesanan servis masuk dari pelanggan.'
                                : 'Jadwal Anda ditutup sementara hari ini.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isAvailable ? Colors.green.shade700 : Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _isTogglingStatus
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Switch(
                            value: isAvailable,
                            activeColor: Colors.green,
                            onChanged: (val) => _toggleAvailability(val),
                          ),
                  ],
                ),
              );
            },
          ),
          // 3. MENU AKSI CEPAT TEKNISI (Gaya Customer: Squircle Pastel ke Samping)
          _quickCategorySection(),
          const SizedBox(height: 20),

          // 4. STATISTIK 4 KOTAK MODERN
          Row(
            children: [
              Expanded(
                child: _statWebCard(
                  title: 'Total Booking',
                  value: totalBooking.toString(),
                  icon: Icons.calendar_today_rounded,
                  iconColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statWebCard(
                  title: 'Sedang Aktif',
                  value: activeBookings.length.toString(),
                  icon: Icons.hourglass_top_rounded,
                  iconColor: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statWebCard(
                  title: 'Selesai',
                  value: completedBookings.length.toString(),
                  icon: Icons.check_circle_rounded,
                  iconColor: Colors.green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ratingWebCard(rating: 5.0),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 5. TABS PEKERJAAN SAYA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Tugas Saya',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${activeBookings.length} Aktif',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tabFilterButton(
                  index: 0,
                  icon: Icons.hourglass_top_rounded,
                  label: 'Booking Aktif (${activeBookings.length})',
                ),
                const SizedBox(width: 8),
                _tabFilterButton(
                  index: 1,
                  icon: Icons.calendar_month_outlined,
                  label: 'Mendatang (${upcomingBookings.length})',
                ),
                const SizedBox(width: 8),
                _tabFilterButton(
                  index: 2,
                  icon: Icons.check_circle_outline,
                  label: 'Selesai (${completedBookings.length})',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              List<Booking> currentList = [];
              String emptyMessage = '';

              if (_activeTabFilter == 0) {
                currentList = activeBookings;
                emptyMessage =
                    'Tidak ada booking aktif saat ini. Anda sedang tidak memiliki tugas berjalan.';
              } else if (_activeTabFilter == 1) {
                currentList = upcomingBookings;
                emptyMessage = 'Tidak ada jadwal pekerjaan mendatang saat ini.';
              } else {
                currentList = completedBookings;
                emptyMessage = 'Belum ada riwayat pekerjaan yang selesai.';
              }

              if (currentList.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.inbox_outlined,
                          size: 28,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        emptyMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: currentList.map(_technicianBookingCard).toList(),
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // --- HALAMAN PESANAN MASUK ---
  Widget _incomingOrdersPage() {
    final activeOrders = _bookings.where((b) => b.isActive || b.isPending).toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pesanan Masuk',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Daftar pesanan servis yang ditugaskan kepada Anda',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${activeOrders.length} Aktif',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_bookings.isEmpty)
            const AppEmptyState(
              icon: Icons.inbox_outlined,
              title: 'Belum Ada Pesanan',
              description: 'Pesanan masuk dari pelanggan akan tampil di sini saat ada order baru.',
            )
          else
            ..._bookings.map(_incomingOrderCard),
          const SizedBox(height: 24),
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

  // --- HALAMAN RIWAYAT PEKERJAAN ---
  Widget _historyPage() {
    // Menyaring daftar riwayat berdasarkan status
    final historyList = _bookings.where((b) {
      final s = b.status.toLowerCase().trim();
      return s == 'completed' || s == 'selesai' || s == 'cancelled' || s == 'dibatalkan';
    }).toList();

    final filteredHistory = historyList.where((b) {
      final s = b.status.toLowerCase().trim();
      if (_historyFilter == 'completed') {
        return b.isCompleted;
      } else if (_historyFilter == 'cancelled') {
        return s == 'cancelled' || s == 'dibatalkan';
      }
      return true; // 'semua'
    }).toList();

    final totalCompleted = historyList.where((b) => b.isCompleted).length;
    final totalCancelled = historyList.where((b) {
      final s = b.status.toLowerCase().trim();
      return s == 'cancelled' || s == 'dibatalkan';
    }).length;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Header Riwayat
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Pekerjaan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Catatan pesanan servis yang telah tuntas atau dibatalkan',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. KARTU STATISTIK RINGKASAN RIWAYAT (Split Card)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Total Selesai
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: Colors.green.shade700,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selesai',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$totalCompleted Order',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 36,
                  color: AppColors.border,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                ),
                // Total Dibatalkan
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.cancel_rounded,
                          color: Colors.red.shade700,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dibatalkan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$totalCancelled Order',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. CHIP FILTER STATUS (Semua / Selesai / Dibatalkan)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _historyFilterChip('Semua (${historyList.length})', 'semua'),
                const SizedBox(width: 8),
                _historyFilterChip('Selesai ($totalCompleted)', 'completed'),
                const SizedBox(width: 8),
                _historyFilterChip('Dibatalkan ($totalCancelled)', 'cancelled'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. DAFTAR KARTU RIWAYAT DENGAN TOMBOL DETAIL
          if (filteredHistory.isEmpty)
            const AppEmptyState(
              icon: Icons.history_outlined,
              title: 'Riwayat Kosong',
              description: 'Pekerjaan yang telah selesai atau dibatalkan akan muncul di sini.',
            )
          else
            ...filteredHistory.map(_historyDetailCard),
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

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // 1. KARTU HEADER PROFIL TEKNISI
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: AppColors.primaryLight,
                          backgroundImage: (_user.photoUrl.isNotEmpty)
                              ? NetworkImage(_user.photoUrl.startsWith('http')
                                  ? _user.photoUrl
                                  : 'http://10.0.2.2:8000/storage/${_user.photoUrl}')
                                  as ImageProvider
                              : null,
                          child: _user.photoUrl.isEmpty
                              ? Text(
                                  _user.name.isNotEmpty
                                      ? _user.name.substring(0, 1).toUpperCase()
                                      : 'T',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _user.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'PRO',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.amber,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _user.email,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _user.specialization.isEmpty
                                      ? 'Teknisi Umum'
                                      : _user.specialization,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _user.yearsExperience == 0
                                      ? 'Pengalaman Baru'
                                      : '${_user.yearsExperience} Thn Pengalaman',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 14),

                // Detail Kontak & Lokasi
                _infoRow(
                  Icons.phone_outlined,
                  _user.phone.isEmpty ? 'Nomor HP belum diatur' : _user.phone,
                ),
                _infoRow(
                  Icons.location_on_outlined,
                  _user.address.isEmpty ? 'Alamat domisili belum diatur' : _user.address,
                ),
                if (_user.description.isNotEmpty)
                  _infoRow(
                    Icons.description_outlined,
                    _user.description,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. MINI STATS BAR
          Row(
            children: [
              Expanded(
                child: _profileMiniStat(
                  icon: Icons.check_circle_rounded,
                  color: Colors.green,
                  label: 'Selesai',
                  value: '$completedBookings',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _profileMiniStat(
                  icon: Icons.star_rounded,
                  color: Colors.amber,
                  label: 'Rating',
                  value: '5.0 ⭐',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _profileMiniStat(
                  icon: Icons.verified_rounded,
                  color: AppColors.primary,
                  label: 'Status',
                  value: _user.status.toLowerCase().contains('inactive')
                      ? 'Libur'
                      : 'Aktif',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3. MENU PENGATURAN GRUP 1: AKUN & KEAMANAN
          const Text(
            'Akun & Keamanan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_outlined,
                        size: 19, color: AppColors.primary),
                  ),
                  title: const Text('Perbarui Profil Teknisi',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Foto, keahlian, pengalaman, dan kontak',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _navigateToEditProfile,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.lock_outline_rounded,
                        size: 19, color: Colors.blue.shade700),
                  ),
                  title: const Text('Ganti Password',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Perbarui kata sandi akun secara berkala',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _showChangePasswordDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. MENU PENGATURAN GRUP 2: FINANSIAL & ULASAN
          const Text(
            'Finansial & Reputasi',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.account_balance_wallet_outlined,
                        size: 19, color: Colors.green.shade700),
                  ),
                  title: const Text('Dompet & Penghasilan',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Cek komisi servis dan riwayat pencairan',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EarningsScreen(
                          bookings: _bookings,
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.star_outline_rounded,
                        size: 19, color: Colors.amber),
                  ),
                  title: const Text('Ulasan & Penilaian Pelanggan',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Feedback dan testimoni dari pelanggan',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReviewsScreen(
                          averageRating: 5.0,
                          totalReviews: 0,
                          ratingBreakdown: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
                          reviewsList: [],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. MENU PENGATURAN GRUP 3: BANTUAN & INFO
          const Text(
            'Dukungan & Informasi',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.support_agent_rounded,
                        size: 19, color: Colors.teal.shade700),
                  ),
                  title: const Text('Pusat Bantuan Mitra',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Hubungi admin JASAKU via WhatsApp',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: _openHelpSheet,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.info_outline_rounded,
                        size: 19, color: Colors.purple.shade700),
                  ),
                  title: const Text('Tentang JASAKU Mitra',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Versi 2.1.0 • Aplikasi Teknisi Resmi',
                      style: TextStyle(fontSize: 11.5)),
                  trailing: const Icon(Icons.chevron_right, size: 20),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'JASAKU Mitra Teknisi',
                      applicationVersion: 'v2.1.0 (Politech Edition)',
                      applicationIcon: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.engineering_rounded,
                          color: AppColors.primary,
                          size: 28,
                        ),
                      ),
                      children: const [
                        Text(
                          'Aplikasi resmi mitra teknisi JASAKU untuk melayani kebutuhan pemeliharaan AC, elektronik, dan gadget secara profesional.',
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 6. TOMBOL LOGOUT MODERN
          OutlinedButton.icon(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(
                color: AppColors.dangerLight,
                width: 1.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text(
              'Keluar dari Akun Teknisi',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(height: 30),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          Icon(icon, size: 28, color: iconColor.withOpacity(0.5)),
        ],
      ),
    );
  }

  Widget _ratingWebCard({required double rating}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rating Rata-rata',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ...List.generate(
                5,
                    (index) => Icon(
                  index < rating.floor()
                      ? Icons.star
                      : Icons.star_border_rounded,
                  size: 16,
                  color: Colors.amber,
                ),
              ),
              const Spacer(),
              const Icon(Icons.star, size: 24, color: Colors.amber),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${rating.toStringAsFixed(1)}/5.0',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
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
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ReviewsScreen(
                        averageRating: 5.0,
                        totalReviews: 0,
                        customerSatisfaction: 'Sangat Baik',
                        ratingBreakdown: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
                        reviewsList: [],
                      ),
                    ),
                  );
                },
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
