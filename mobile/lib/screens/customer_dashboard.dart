import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/invoice.dart';
import '../models/payment.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_section_header.dart';
import '../widgets/app_status_badge.dart';
import '../widgets/ai_assistant_card.dart';
import '../widgets/booking_card.dart';
import 'ai_chat_screen.dart';
import 'login_screen.dart';
import 'order_page.dart';
import 'service_catalog_page.dart';
import 'notification_page.dart';

class CustomerDashboard extends StatefulWidget {
  final User initialUser;

  const CustomerDashboard({super.key, required this.initialUser});

  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  int _selectedIndex = 0;
  int _unreadNotificationCount = 0;
  late User _user;

  List<Booking> _bookings = [];
  List<Invoice> _invoices = [];
  bool _isLoading = true;
  String _historyFilter = 'all';

  @override
  void initState() {
    super.initState();

    // Inisialisasi user dari data yang dikirim sebelumnya
    _user = widget.initialUser;

    // Setelah user tersedia, ambil data terbaru dari API
    _loadData();
    _loadNotificationCount();
  }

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

  Future<void> _openNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationPage(
          isTechnician: false,
        ),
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
      ]);

      if (!mounted) return;
      setState(() {
        _user = results[0] as User;
        _bookings = results[1] as List<Booking>;
        _invoices = results[2] as List<Invoice>;
        _isLoading = false;
      });
      _loadNotificationCount();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e.toString());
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homePage(),
      OrderPage(
        onCreated: () {
          _loadData();
          setState(() => _selectedIndex = 0);
        },
      ),
      _historyPage(),
      _profilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      // =====================================================
      // DRAWER LENGKAP — info user, statistik, layanan, navigasi
      // =====================================================
      drawer: Builder(builder: (context) {
        final totalBookings = _bookings.length;
        final completedBookings = _bookings.where((b) => b.isCompleted).length;
        final activeBookings = _bookings.where((b) => b.isActive).length;

        return Drawer(
          width: MediaQuery.of(context).size.width * 0.80,
          child: Column(
            children: [
              // ── HEADER: Info User ──────────────────────────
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
                    colors: [AppColors.primary, Color(0xFF1565C0)],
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
                          child: Text(
                            _user.name.isNotEmpty
                                ? _user.name[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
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

              // ── ISI DRAWER ─────────────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    // Seksi: Layanan
                    _drawerSectionLabel('🛠️  Pilih Layanan'),
                    _drawerServiceItem(
                      icon: Icons.ac_unit_rounded,
                      label: 'Servis AC',
                      subtitle: 'Pembersihan & perbaikan AC',
                      iconColor: AppColors.primary,
                      iconBg: AppColors.primaryLight,
                      onTap: () {
                        Navigator.pop(context);
                        _openCatalog(category: 'AC');
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.smartphone_rounded,
                      label: 'Servis Gadget',
                      subtitle: 'HP, tablet, laptop & lainnya',
                      iconColor: AppColors.success,
                      iconBg: AppColors.successLight,
                      onTap: () {
                        Navigator.pop(context);
                        _openCatalog(category: 'Gadget');
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.category_outlined,
                      label: 'Semua Layanan',
                      subtitle: 'Lihat seluruh katalog',
                      iconColor: Colors.deepPurple,
                      iconBg: Colors.deepPurple.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        _openCatalog();
                      },
                    ),

                    const Divider(height: 20, indent: 16, endIndent: 16),

                    // Seksi: Navigasi
                    _drawerSectionLabel('📋  Navigasi'),
                    _drawerServiceItem(
                      icon: Icons.add_circle_outline_rounded,
                      label: 'Pesan Sekarang',
                      subtitle: 'Buat booking baru',
                      iconColor: Colors.teal,
                      iconBg: Colors.teal.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 1);
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.receipt_long_outlined,
                      label: 'Riwayat Pesanan',
                      subtitle: 'Lihat semua transaksi',
                      iconColor: Colors.orange,
                      iconBg: Colors.orange.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 2);
                      },
                    ),
                    _drawerServiceItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Profil Saya',
                      subtitle: 'Edit informasi akun',
                      iconColor: Colors.blueGrey,
                      iconBg: Colors.blueGrey.shade50,
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _selectedIndex = 3);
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
                  'JASAKU © 2026',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                Icons.ac_unit_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            const Text('JASAKU'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui Data',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
          IconButton(
            tooltip: 'Notifikasi',
            onPressed: _openNotifications,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 25,
                ),

                if (_unreadNotificationCount > 0)
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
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
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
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
          : IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Booking',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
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

  Widget _homePage() {
    final active = _bookings.where((b) => b.isActive).length;
    final completed = _bookings.where((b) => b.isCompleted).length;

    // Tagihan yang belum lunas
    final unpaidInvoices = _invoices
        .where((inv) => !inv.isPaid && !inv.hasPendingPayment)
        .toList();
    final pendingInvoices = _invoices
        .where((inv) => inv.hasPendingPayment)
        .toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. BANNER / HERO PROMO LAYANAN
          _welcomeHero(),
          const SizedBox(height: 20),

          // 2. KATEGORI LAYANAN UNGGULAN
          _quickCategorySection(),
          const SizedBox(height: 20),

          AiAssistantCard(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            ),
          ),
          const SizedBox(height: 20),

          // 3. BANNER TAGIHAN BELUM BAYAR (muncul jika ada)
          if (unpaidInvoices.isNotEmpty)
            _unpaidBanner(unpaidInvoices.length, unpaidInvoices
                .fold(0.0, (sum, inv) => sum + inv.remainingAmount)),
          if (pendingInvoices.isNotEmpty)
            _pendingBanner(pendingInvoices.length),
          if (unpaidInvoices.isNotEmpty || pendingInvoices.isNotEmpty)
            const SizedBox(height: 14),

          // 4. STATISTIK — chip horizontal modern
          Row(
            children: [
              _statChip(
                icon: Icons.receipt_long_rounded,
                label: 'Total',
                value: _bookings.length,
                color: AppColors.primary,
                onTap: () => setState(() {
                  _historyFilter = 'all';
                  _selectedIndex = 2;
                }),
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.check_circle_rounded,
                label: 'Selesai',
                value: completed,
                color: Colors.green,
                onTap: () => setState(() {
                  _historyFilter = 'completed';
                  _selectedIndex = 2;
                }),
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.pending_rounded,
                label: 'Aktif',
                value: active,
                color: Colors.orange,
                onTap: () => setState(() {
                  _historyFilter = 'active';
                  _selectedIndex = 2;
                }),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 4. SECTION TAGIHAN BELUM LUNAS
          if (unpaidInvoices.isNotEmpty) ...[
            AppSectionHeader(
              title: 'Tagihan Belum Lunas',
              count: unpaidInvoices.length,
              actionLabel: 'Lihat Semua',
              onAction: () => setState(() {
                _historyFilter = 'invoices';
                _selectedIndex = 2;
              }),
            ),
            const SizedBox(height: 8),
            ...unpaidInvoices.take(2).map((inv) => _homeInvoiceCard(inv)),
            const SizedBox(height: 20),
          ],

          // 5. BAGIAN PEMESANAN TERBARU
          AppSectionHeader(
            title: 'Pemesanan Terbaru',
            count: _bookings.length,
            actionLabel: _bookings.isNotEmpty ? 'Lihat Semua' : null,
            onAction: () => setState(() => _selectedIndex = 2),
          ),
          const SizedBox(height: 8),
          if (_bookings.isEmpty)
            AppEmptyState(
              icon: Icons.calendar_month_outlined,
              title: 'Belum Ada Booking',
              description: 'Pesan layanan perbaikan AC atau gadget dengan mudah.',
              actionLabel: 'Pesan Sekarang',
              onAction: () => setState(() => _selectedIndex = 1),
            )
          else
            ..._bookings.take(3).map(_renderBookingCard),

          const SizedBox(height: 20),

          // 6. KATALOG LAYANAN — dibuka via tombol samping (floating side button)
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  /// Banner merah: tagihan belum bayar sama sekali
  Widget _unpaidBanner(int count, double totalAmount) {
    return GestureDetector(
      onTap: () => setState(() {
        _historyFilter = 'invoices';
        _selectedIndex = 2;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3F3),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Tagihan Belum Dibayar',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Total: ${formatRupiah(totalAmount)}',
                    style: TextStyle(fontSize: 12, color: Colors.red.shade400),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Bayar Kini',
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Banner kuning: pembayaran menunggu konfirmasi
  Widget _pendingBanner(int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: GestureDetector(
        onTap: () => setState(() {
          _historyFilter = 'invoices';
          _selectedIndex = 2;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: Row(
            children: [
              const Icon(Icons.hourglass_top_rounded, color: Colors.orange, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$count pembayaran sedang menunggu konfirmasi admin.',
                  style: const TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.orange, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  /// Kartu tagihan ringkas di beranda
  Widget _homeInvoiceCard(Invoice invoice) {
    final service = invoice.booking?['service'];
    final serviceName = service != null
        ? service['name']?.toString() ?? 'Booking #${invoice.bookingId}'
        : 'Booking #${invoice.bookingId}';

    return GestureDetector(
      onTap: () {
        setState(() {
          _historyFilter = 'invoices';
          _selectedIndex = 2;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade100),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.receipt_outlined, color: Colors.red, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    invoice.invoiceNumber,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatRupiah(invoice.remainingAmount > 0
                      ? invoice.remainingAmount
                      : invoice.total),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Belum Bayar',
                    style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcomeHero() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A8A), // Rich Navy
            Color(0xFF2563EB), // Primary Blue
            Color(0xFF3B82F6), // Vibrant Blue
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Background decorative circle 1
          Positioned(
            right: -25,
            top: -25,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          // Background decorative circle 2
          Positioned(
            right: 40,
            bottom: -35,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top user info row
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        _user.name.isNotEmpty ? _user.name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text('👋', style: TextStyle(fontSize: 15)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Selamat datang di JASAKU Service',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified, color: Colors.amber, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Customer',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Solusi Servis Cepat & Bergaransi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pesan teknisi terpercaya untuk AC dan gadget Anda sekarang. Cepat, transparan, dan mudah.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => setState(() => _selectedIndex = 1),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text(
                    'Pesan Servis Sekarang',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1D4ED8),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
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
          'Layanan Unggulan',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _quickCategoryItem(
              icon: Icons.ac_unit_rounded,
              label: 'Servis AC',
              color: const Color(0xFF0284C7),
              bgColor: const Color(0xFFE0F2FE),
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            _quickCategoryItem(
              icon: Icons.devices_rounded,
              label: 'Gadget',
              color: const Color(0xFF7C3AED),
              bgColor: const Color(0xFFEDE9FE),
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            _quickCategoryItem(
              icon: Icons.build_circle_rounded,
              label: 'Perawatan',
              color: const Color(0xFF059669),
              bgColor: const Color(0xFFD1FAE5),
              onTap: () => setState(() => _selectedIndex = 1),
            ),
            _quickCategoryItem(
              icon: Icons.support_agent_rounded,
              label: 'Bantuan CS',
              color: const Color(0xFFD97706),
              bgColor: const Color(0xFFFEF3C7),
              onTap: () => _openHelpSheet(),
            ),
          ],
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
              border: Border.all(color: color.withValues(alpha: 0.15)),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.08),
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
                    child: const Icon(Icons.support_agent_rounded, color: AppColors.primary, size: 26),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pusat Bantuan JASAKU',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Siap melayani kebutuhan servis Anda',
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
                title: const Text('WhatsApp Customer Care', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('0812-3456-7890 (Setiap Hari 08:00 - 20:00 WIB)', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Menghubungi Customer Service JASAKU: 0812-3456-7890'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.email_outlined, color: AppColors.primary, size: 20),
                ),
                title: const Text('Email Dukungan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('support@jasaku.com', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.help_outline_rounded, color: Colors.orange, size: 20),
                ),
                title: const Text('Garansi & Syarat Layanan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('Garansi perbaikan 30 hari untuk setiap pesanan', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right, size: 20),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statGridCard({
    required String title,
    required String value,
    required Color color,
    bool isCurrency = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: isCurrency ? 15 : 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  /// Chip statistik horizontal modern (pengganti grid kotak)
  Widget _statChip({
    required IconData icon,
    required String label,
    required int value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: color.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _qrisCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Text(
            'Scan QRIS untuk membayar',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Image.network(
            AppConfig.qrisImageUrl,
            height: 220,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Kode QRIS belum tersedia. Hubungi admin JASAKU.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Setelah membayar, klik Kirim Pembayaran.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  /// Label seksi di dalam Drawer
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

  /// Chip statistik kecil di header Drawer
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
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  /// Item menu di dalam Drawer layanan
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
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  void _openCatalog({String category = 'Semua'}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServiceCatalogPage(
          initialCategory: category,
          onCreated: () {
            _loadData();
            setState(() => _selectedIndex = 0);
          },
        ),
      ),
    );
  }

  /// Bottom sheet berisi daftar kategori layanan yang tersedia
  void _showServicesBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Judul
              Row(
                children: const [
                  Icon(Icons.grid_view_rounded, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Tersedia Layanan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Grid layanan
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.95,
                children: [
                  _serviceItem(
                    icon: Icons.ac_unit_rounded,
                    label: 'Servis AC',
                    color: AppColors.primary,
                    background: AppColors.primaryLight,
                    onTap: () {
                      Navigator.pop(context);
                      _openCatalog(category: 'AC');
                    },
                  ),
                  _serviceItem(
                    icon: Icons.smartphone_rounded,
                    label: 'Servis Gadget',
                    color: AppColors.success,
                    background: AppColors.successLight,
                    onTap: () {
                      Navigator.pop(context);
                      _openCatalog(category: 'Gadget');
                    },
                  ),
                  _serviceItem(
                    icon: Icons.build_circle_outlined,
                    label: 'Semua Layanan',
                    color: Colors.deepPurple,
                    background: Colors.deepPurple.shade50,
                    onTap: () {
                      Navigator.pop(context);
                      _openCatalog();
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Item layanan dalam bottom sheet
  Widget _serviceItem({
    required IconData icon,
    required String label,
    required Color color,
    required Color background,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _catalogShortcut({
    required IconData icon,
    required String label,
    required String category,
    required Color color,
    required Color background,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => _openCatalog(category: category),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyPage() {
    final filteredBookings = _filteredHistoryBookings();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. JUDUL HALAMAN
          Row(
            children: [
              const Icon(Icons.event_note_rounded, color: AppColors.primary, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Pemesanan Saya',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. FILTER CHIPS
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('all', 'Semua (${_bookings.length})'),
                const SizedBox(width: 8),
                _filterChip('active', 'Aktif'),
                const SizedBox(width: 8),
                _filterChip('completed', 'Selesai'),
                const SizedBox(width: 8),
                _filterChip('cancelled', 'Dibatalkan'),
                const SizedBox(width: 8),
                _filterChip('invoices', 'Tagihan (${_invoices.length})'),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 3. DAFTAR PEMESANAN / TAGIHAN
          if (_historyFilter == 'invoices') ...[
            if (_invoices.isEmpty)
              const AppEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Tidak Ada Tagihan',
                description: 'Semua tagihan layanan Anda akan muncul di sini.',
              )
            else
              ..._invoices.map(_invoiceCard),
          ] else ...[
            if (filteredBookings.isEmpty)
              AppEmptyState(
                icon: Icons.event_busy_outlined,
                title: 'Tidak Ada Riwayat',
                description: 'Tidak ditemukan data pemesanan untuk filter ini.',
                actionLabel: _historyFilter != 'all' ? 'Reset Filter' : null,
                onAction: () => setState(() => _historyFilter = 'all'),
              )
            else
              ...filteredBookings.map(_renderBookingCard),
          ],
        ],
      ),
    );
  }

  // Helper Widget untuk 4 Kotak Kartu Statistik di Riwayat
  Widget _historyStatCard(String title, String value, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border(
          left: BorderSide(color: accentColor, width: 4),
          top: const BorderSide(color: AppColors.border),
          right: const BorderSide(color: AppColors.border),
          bottom: const BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String filterKey, String label) {
    final isSelected = _historyFilter == filterKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _historyFilter = filterKey),
      selectedColor: AppColors.primaryLight,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
      ),
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
        width: 1,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }

  List<Booking> _filteredHistoryBookings() {
    switch (_historyFilter) {
      case 'active':
        return _bookings.where((b) => b.isActive).toList();
      case 'completed':
        return _bookings.where((b) => b.isCompleted).toList();
      case 'cancelled':
        return _bookings.where((b) => b.isCancelled).toList();
      default:
        return _bookings;
    }
  }

  Widget _renderBookingCard(Booking booking) {
    return BookingCard(
      booking: booking,
      actionButtons: [
        if (booking.isPending) ...[
          OutlinedButton.icon(
            onPressed: () => _showRescheduleDialog(booking),
            icon: const Icon(Icons.edit_calendar_rounded, size: 14),
            label: const Text('Ubah Jadwal', style: TextStyle(fontSize: 12)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primaryLight, width: 1.2),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _showCancelBookingDialog(booking),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.dangerLight, width: 1.2),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('Batalkan', style: TextStyle(fontSize: 12)),
          ),
        ],
        if (booking.isCompleted) ...[
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: () => _showRatingDialog(booking),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: AppColors.primaryDark,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, size: 16, color: AppColors.warning),
                const SizedBox(width: 4),
                Text(
                  booking.hasRating ? 'Ubah Rating' : 'Beri Rating',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _invoiceCard(Invoice invoice) {
    final service = invoice.booking?['service'];
    final serviceName = service is Map
        ? service['name']?.toString() ?? 'Booking #${invoice.bookingId}'
        : 'Booking #${invoice.bookingId}';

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
                Text(
                  invoice.invoiceNumber,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                AppStatusBadge(
                  status: invoice.hasPendingPayment
                      ? 'pending'
                      : invoice.status,
                  isInvoice: true,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              serviceName,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              'Jatuh tempo: ${formatDate(invoice.dueDate)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Tagihan',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                    Text(
                      formatRupiah(invoice.total),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => _showPaymentHistoryDialog(invoice),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Riwayat', style: TextStyle(fontSize: 12)),
                    ),
                    if (!invoice.isPaid && !invoice.hasPendingPayment) ...[
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => _showPaymentDialog(invoice),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        child: const Text('Bayar', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCancelBookingDialog(Booking booking) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Booking'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Apakah Anda yakin ingin membatalkan booking ${booking.service?.name ?? ''}?',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alasan pembatalan',
                hintText: 'Contoh: Ada keperluan mendadak',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                _showError('Alasan pembatalan wajib diisi.');
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      reasonController.dispose();
      return;
    }

    try {
      await ApiService.cancelBooking(booking.id, reason: reasonController.text);
      await _loadData();
      _showSuccess('Booking berhasil dibatalkan.');
    } catch (e) {
      _showError(e.toString());
    } finally {
      reasonController.dispose();
    }
  }

  Future<void> _showRescheduleDialog(Booking booking) async {
    final now = DateTime.now();
    final currentScheduled = booking.scheduledDate;
    DateTime selectedDate = (currentScheduled != null && currentScheduled.isAfter(now))
        ? currentScheduled
        : now.add(const Duration(minutes: 30));
    TimeOfDay selectedTime = TimeOfDay(
      hour: selectedDate.hour,
      minute: selectedDate.minute,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final formattedDate =
                '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}';
            final formattedTime =
                '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')} WIB';

            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.edit_calendar_rounded, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Ubah Jadwal Servis', style: TextStyle(fontSize: 18)),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilih tanggal dan waktu baru untuk pesanan ${booking.service?.name ?? ''}:',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),

                  // Pilih Tanggal
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    leading: const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
                    title: const Text('Tanggal Servis', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    subtitle: Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    trailing: const Icon(Icons.arrow_drop_down),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate.isBefore(now) ? now : selectedDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: now.add(const Duration(days: 60)),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),

                  // Pilih Jam
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    leading: const Icon(Icons.access_time_rounded, color: AppColors.primary),
                    title: const Text('Waktu Servis', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    subtitle: Text(formattedTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    trailing: const Icon(Icons.arrow_drop_down),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setDialogState(() {
                          selectedTime = picked;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '* Minimal 30 menit dari waktu saat ini agar teknisi dapat bersiap.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted, fontStyle: FontStyle.italic),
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
                    final chosen = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                    final minAllowed = DateTime.now().add(const Duration(minutes: 30));
                    if (chosen.isBefore(minAllowed)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Jadwal servis baru minimal 30 menit dari waktu saat ini.'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }
                    Navigator.pop(context, true);
                  },
                  child: const Text('Simpan Jadwal'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    final chosen = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    setState(() => _isLoading = true);
    try {
      await ApiService.rescheduleBooking(booking.id, chosen);
      await _loadData();
      _showSuccess('Jadwal berhasil diubah dan teknisi telah diberi tahu.');
    } catch (e) {
      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }

  Future<void> _showPaymentDialog(Invoice invoice) async {
    final amount = TextEditingController(
      text: invoice.remainingAmount > 0
          ? invoice.remainingAmount.toStringAsFixed(0)
          : invoice.total.toStringAsFixed(0),
    );
    final reference = TextEditingController();
    final notes = TextEditingController();
    var method = 'qris';
    String? dialogError;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final parsedAmount =
                double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;

            if (parsedAmount <= 0) {
              setDialogState(
                      () => dialogError = 'Nominal pembayaran tidak valid.');
              return;
            }

            if (invoice.remainingAmount > 0 &&
                parsedAmount > invoice.remainingAmount) {
              setDialogState(
                      () => dialogError = 'Nominal melebihi sisa tagihan.');
              return;
            }

            Navigator.pop(context, true);
          }

          return AlertDialog(
            title: const Text('Konfirmasi Pembayaran'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dialogError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.dangerLight,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        dialogError!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Nominal Bayar'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(labelText: 'Metode Pembayaran'),
                    items: const [
                      DropdownMenuItem(value: 'qris', child: Text('QRIS (Scan & Bayar)')),
                      DropdownMenuItem(value: 'cash', child: Text('Bayar Tunai ke Teknisi')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          method = value;
                          dialogError = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notes,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Contoh: Pelunasan servis',
                    ),
                  ),
                  if (method == 'cash') ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Serahkan uang tunai langsung kepada teknisi saat layanan dilakukan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (method == 'qris') ...[
                    const SizedBox(height: 12),
                    _qrisCard(),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reference,
                      decoration: const InputDecoration(
                        labelText: 'ID Transaksi QRIS (Opsional)',
                        hintText: 'Contoh: TRX-982312',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: submit,
                child: const Text('Kirim Pembayaran'),
              ),
            ],
          );
        },
      ),
    );

    if (submitted != true) {
      amount.dispose();
      reference.dispose();
      notes.dispose();
      return;
    }

    final parsedAmount =
        double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;

    try {
      await ApiService.submitPayment(
        invoiceId: invoice.id,
        amount: parsedAmount,
        paymentMethod: method,
        referenceNumber: reference.text,
        paymentProofPath: null,
        notes: notes.text,
      );
      await _loadData();
      _showSuccess('Bukti pembayaran berhasil dikirim untuk verifikasi.');
    } catch (e) {
      _showError(e.toString());
    } finally {
      amount.dispose();
      reference.dispose();
      notes.dispose();
    }
  }

  Future<void> _showPaymentHistoryDialog(Invoice invoice) async {
    try {
      final payments = await ApiService.getInvoicePayments(invoice.id);
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Riwayat Pembayaran'),
          content: SizedBox(
            width: double.maxFinite,
            child: payments.isEmpty
                ? const Text(
              'Belum ada pembayaran yang tercatat.',
              style: TextStyle(color: AppColors.textSecondary),
            )
                : ListView(
              shrinkWrap: true,
              children: payments.map((Payment p) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(Icons.payment,
                        size: 18, color: AppColors.primary),
                  ),
                  title: Text(
                    formatRupiah(p.amount),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${paymentMethodLabel(p.paymentMethod)} • ${paymentStatusLabel(p.status)}\nRef: ${p.referenceNumber.isEmpty ? '-' : p.referenceNumber}',
                    style: const TextStyle(fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _showRatingDialog(Booking booking) async {
    final review = TextEditingController(
      text: booking.rating?['review']?.toString() ?? '',
    );
    var rating = int.tryParse(booking.rating?['rating']?.toString() ?? '') ?? 5;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Beri Rating Layanan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: rating,
                decoration: const InputDecoration(labelText: 'Tingkat Kepuasan'),
                items: const [
                  DropdownMenuItem(value: 5, child: Text('5 - Sangat Memuaskan')),
                  DropdownMenuItem(value: 4, child: Text('4 - Baik')),
                  DropdownMenuItem(value: 3, child: Text('3 - Cukup')),
                  DropdownMenuItem(value: 2, child: Text('2 - Kurang Puas')),
                  DropdownMenuItem(value: 1, child: Text('1 - Buruk')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => rating = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: review,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Ulasan Anda',
                  hintText: 'Bagikan pengalaman servis teknisi kami...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan Ulasan'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true) {
      review.dispose();
      return;
    }

    if (review.text.trim().isEmpty) {
      review.dispose();
      _showError('Ulasan wajib diisi.');
      return;
    }

    try {
      await ApiService.submitRating(
        bookingId: booking.id,
        rating: rating,
        review: review.text,
      );
      await _loadData();
      _showSuccess('Terima kasih atas rating dan ulasan Anda.');
    } catch (e) {
      _showError(e.toString());
    } finally {
      review.dispose();
    }
  }

  Widget _profilePage() {
    final completedCount = _bookings.where((b) => b.isCompleted).length;
    final unpaidCount = _invoices.where((inv) => !inv.isPaid).length;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. KARTU HEADER PROFIL
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2563EB).withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _user.name.isNotEmpty
                              ? _user.name.substring(0, 1).toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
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
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.verified, color: AppColors.primary, size: 16),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _user.email,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Pelanggan Setia',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 14),
                _profileInfoTile(
                  icon: Icons.phone_outlined,
                  title: 'Nomor Telepon',
                  value: _user.phone.isEmpty ? 'Belum ditambahkan' : _user.phone,
                ),
                const SizedBox(height: 10),
                _profileInfoTile(
                  icon: Icons.location_on_outlined,
                  title: 'Alamat Servis Utama',
                  value: _user.address.isEmpty ? 'Belum ditambahkan' : _user.address,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 2. RINGKASAN AKTIVITAS
          Row(
            children: [
              _profileStatMini(
                label: 'Total Booking',
                value: '${_bookings.length}',
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              _profileStatMini(
                label: 'Selesai',
                value: '$completedCount',
                color: Colors.green,
              ),
              const SizedBox(width: 10),
              _profileStatMini(
                label: 'Tagihan Aktif',
                value: '$unpaidCount',
                color: unpaidCount > 0 ? Colors.red : Colors.grey,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3. MENU PENGATURAN AKUN
          const Text(
            'Pengaturan Akun',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _profileActionTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Perbarui Data Profil',
                    subtitle: 'Nama, nomor telepon, dan alamat utama',
                    color: AppColors.primary,
                    onTap: _showEditProfileDialog,
                  ),
                  const Divider(height: 1, indent: 56),
                  _profileActionTile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Ganti Kata Sandi',
                    subtitle: 'Perbarui keamanan sandi akun Anda',
                    color: const Color(0xFF7C3AED),
                    onTap: _showChangePasswordDialog,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 4. MENU TRANSAKSI & BANTUAN
          const Text(
            'Layanan & Bantuan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _profileActionTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Tagihan & Faktur Servis',
                    subtitle: 'Lihat semua riwayat faktur dan invoice',
                    color: const Color(0xFF059669),
                    onTap: () => setState(() {
                      _historyFilter = 'invoices';
                      _selectedIndex = 2;
                    }),
                  ),
                  const Divider(height: 1, indent: 56),
                  _profileActionTile(
                    icon: Icons.support_agent_rounded,
                    title: 'Pusat Bantuan & Customer Service',
                    subtitle: 'Hubungi WhatsApp CS dan panduan layanan',
                    color: const Color(0xFFD97706),
                    onTap: _openHelpSheet,
                  ),
                  const Divider(height: 1, indent: 56),
                  _profileActionTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang Aplikasi JASAKU',
                    subtitle: 'Versi 1.2.0 • Hak cipta dilindungi',
                    color: AppColors.textSecondary,
                    onTap: () => _showAboutAppDialog(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 5. TOMBOL KELUAR AKUN
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                backgroundColor: AppColors.dangerLight,
                side: const BorderSide(color: Color(0xFFFECACA)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _profileStatMini({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profileActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
    );
  }

  void _showAboutAppDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.ac_unit, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Tentang JASAKU', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'JASAKU Mobile v1.2.0',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            SizedBox(height: 6),
            Text(
              'Platform pemesanan teknisi AC dan perangkat elektronik dengan cepat, transparan, dan bergaransi.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
            ),
            SizedBox(height: 12),
            Text(
              '© 2026 JASAKU App. All rights reserved.',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditProfileDialog() async {
    final name = TextEditingController(text: _user.name);
    final email = TextEditingController(text: _user.email);
    final phone = TextEditingController(text: _user.phone);
    final address = TextEditingController(text: _user.address);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context, false),
            ),
            title: const Text('Edit Profil Customer'),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Avatar dengan tombol kamera melingkar
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.primaryLight,
                        child: Text(
                          _user.name.isNotEmpty
                              ? _user.name.substring(0, 1).toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              _showError('Fitur ubah foto profil belum tersedia.');
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Form Input Fields ala Teknisi
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: email,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Telepon',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: address,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Domisili',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 30),

                // Tombol Aksi (Batal & Simpan Perubahan)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          try {
                            final updated = await ApiService.updateProfile(
                              name: name.text,
                              email: email.text,
                              phone: phone.text,
                              address: address.text,
                            );
                            if (!mounted) return;
                            setState(() => _user = updated);
                            Navigator.pop(context, true);
                            _showSuccess('Profil berhasil diperbarui.');
                          } catch (e) {
                            _showError(e.toString());
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: const Text('Simpan Perubahan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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
              decoration: const InputDecoration(labelText: 'Password Saat Ini'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password Baru (min 8 karakter)'),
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
}
