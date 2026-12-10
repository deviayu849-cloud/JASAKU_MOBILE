import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/invoice.dart';
import '../models/payment.dart';
import '../models/service_item.dart';
import '../models/technician.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_section_header.dart';
import '../widgets/app_status_badge.dart';
import '../widgets/ai_assistant_card.dart';
import '../widgets/booking_card.dart';
import 'account_security_screens.dart';
import 'ai_chat_screen.dart';
import 'invoice_detail_screen.dart';
import 'payment_checkout_screen.dart';
import 'welcome_screen.dart';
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
  List<ServiceItem> _services = [];
  int _carouselIndex = 0;
  int _invoicePage = 1;
  bool _isLoading = true;
  String _historyFilter = 'all';
  StreamSubscription<dynamic>? _notifSub;

  @override
  void initState() {
    super.initState();

    // Inisialisasi user dari data yang dikirim sebelumnya
    _user = widget.initialUser;

    // Setelah user tersedia, ambil data terbaru dari API & pastikan FCM token tersinkron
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
        ApiService.getServices().catchError((_) => <ServiceItem>[]),
      ]);

      if (!mounted) return;
      setState(() {
        _user = results[0] as User;
        _bookings = results[1] as List<Booking>;
        _invoices = results[2] as List<Invoice>;
        _services = results[3] as List<ServiceItem>;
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

  Future<void> _openOrderPage({int? serviceId}) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (routeContext) => Scaffold(
          backgroundColor: AppColors.bg(routeContext),
          appBar: AppBar(title: const Text('Buat Pemesanan')),
          body: OrderPage(
            initialServiceId: serviceId,
            onCreated: () => Navigator.of(routeContext).pop(true),
          ),
        ),
      ),
    );
    if (created == true && mounted) {
      await _loadData();
      setState(() => _selectedIndex = 2);
    }
  }

  void _openChatbot() {
    showJasakuChatbotModal(
      context,
      userName: _user.name,
      userId: _user.id,
      onActionTap: _handleChatbotAction,
    );
  }

  void _handleChatbotAction(ChatbotAction action) {
    switch (action.target) {
      case 'services':
        final category = action.params['category']?.toString();
        if (category != null && category.isNotEmpty) {
          _openCatalog(category: category);
        } else {
          setState(() => _selectedIndex = 1);
        }
        break;
      case 'booking_create':
        final rawId = action.params['service_id'];
        final serviceId = rawId is int ? rawId : int.tryParse('$rawId');
        _openOrderPage(serviceId: serviceId);
        break;
      case 'bookings':
        setState(() => _selectedIndex = 2);
        break;
      case 'invoices':
        setState(() => _selectedIndex = 3);
        break;
      case 'invoice_checkout':
        final rawInvId = action.params['invoice_id'];
        final invoiceId = rawInvId is int ? rawInvId : int.tryParse('$rawInvId');
        Invoice? targetInvoice;
        if (invoiceId != null) {
          for (final inv in _invoices) {
            if (inv.id == invoiceId) {
              targetInvoice = inv;
              break;
            }
          }
        }
        targetInvoice ??=
            _invoices.where((i) => !i.isPaid).isNotEmpty
                ? _invoices.where((i) => !i.isPaid).first
                : null;
        if (targetInvoice != null) {
          Booking? relatedBooking;
          for (final b in _bookings) {
            if (b.id == targetInvoice.bookingId) {
              relatedBooking = b;
              break;
            }
          }
          _openCheckoutScreen(targetInvoice, relatedBooking);
        } else {
          setState(() => _selectedIndex = 3);
        }
        break;
      case 'change_password':
        _openEditPasswordScreen();
        break;
      case 'forgot_password':
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => ForgotPassword2StepScreen(
              email: _user.email,
            ),
          ),
        );
        break;
      case 'edit_profile':
        _openEditProfileScreen();
        break;
      default:
        setState(() => _selectedIndex = 1);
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
      ServiceCatalogPage(
        embedded: true,
        onCreated: () {
          _loadData();
          setState(() => _selectedIndex = 2);
        },
      ),
      _historyPage(),
      _invoicesPage(),
      _profilePage(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      // =====================================================
      // DRAWER — Persis Sidebar Web JASAKU
      // =====================================================
      drawer: Builder(builder: (context) {
        return Drawer(
          width: MediaQuery.of(context).size.width * 0.78,
          backgroundColor: AppColors.surfaceOf(context),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── HEADER: Logo JASAKU + Tombol Tema ──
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
                          border: Border.all(color: AppColors.borderOf(context)),
                        ),
                        child: const Center(child: ThemeToggleButton()),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),

                // ── MENU SIDEBAR PERSIS WEB ──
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
                          'TRANSAKSI SAYA',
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
                        label: 'Pemesanan Saya',
                        isActive: _selectedIndex == 2,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 2);
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.receipt_long_rounded,
                        label: 'Invoice Saya',
                        isActive: _selectedIndex == 3,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 3);
                        },
                      ),
                      _webDrawerItem(
                        context: context,
                        icon: Icons.build_rounded,
                        label: 'Layanan Tersedia',
                        isActive: _selectedIndex == 1,
                        onTap: () {
                          Navigator.pop(context);
                          setState(() => _selectedIndex = 1);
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
          const ThemeToggleButton(),
          IconButton(
            tooltip: 'Perbarui Data',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: _loadData,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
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
          IconButton(
            tooltip: 'Keluar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, size: 21),
          ),
          const SizedBox(width: 6),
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
      floatingActionButton: JasakuChatbotFab(onTap: _openChatbot),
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
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build_rounded),
            label: 'Layanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available_rounded),
            label: 'Pemesanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Invoice',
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
    final completed = _bookings.where((b) => b.isCompleted).length;
    final pending = _bookings.where((b) => b.isPending).length;
    final totalExpense = _invoices
        .where((inv) => inv.isPaid)
        .fold<double>(0.0, (sum, inv) => sum + inv.total);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final overdueInvoices = _invoices.where((inv) {
      if (inv.isPaid || inv.dueDate == null) return false;
      final due = DateTime(inv.dueDate!.year, inv.dueDate!.month, inv.dueDate!.day);
      return due.isBefore(today);
    }).toList();
    final upcomingDueInvoices = _invoices.where((inv) {
      if (inv.isPaid || inv.dueDate == null) return false;
      final due = DateTime(inv.dueDate!.year, inv.dueDate!.month, inv.dueDate!.day);
      final diff = due.difference(today).inDays;
      return diff >= 0 && diff <= 3;
    }).toList();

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
          // 1. HEADER DASHBOARD PELANGGAN (persis Web)
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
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
                      'Dashboard Pelanggan',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      'Selamat datang, ${_user.name}!',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Alert Invoice Jatuh Tempo & Akan Jatuh Tempo (selaras Web)
          if (overdueInvoices.isNotEmpty) ...[
            _dueAlertBanner(
              title: 'Invoice Jatuh Tempo!',
              subtitle:
                  'Anda memiliki ${overdueInvoices.length} invoice jatuh tempo yang harus segera dibayar.',
              color: AppColors.danger,
              icon: Icons.error_outline_rounded,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
            const SizedBox(height: 10),
          ],
          if (upcomingDueInvoices.isNotEmpty) ...[
            _dueAlertBanner(
              title: 'Invoice Akan Jatuh Tempo',
              subtitle:
                  '${upcomingDueInvoices.length} invoice akan jatuh tempo dalam 3 hari ke depan.',
              color: AppColors.warning,
              icon: Icons.schedule_rounded,
              onTap: () => setState(() => _selectedIndex = 3),
            ),
            const SizedBox(height: 16),
          ],

          // 2. STATISTIK 4 KARTU (informasional saja, persis Web)
          Row(
            children: [
              _statChip(
                icon: Icons.calendar_month_rounded,
                label: 'Total Pemesanan',
                valueText: '${_bookings.length}',
                color: AppColors.primary,
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.check_circle_outline_rounded,
                label: 'Selesai',
                valueText: '$completed',
                color: AppColors.success,
                valueColor: AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statChip(
                icon: Icons.hourglass_bottom_rounded,
                label: 'Menunggu',
                valueText: '$pending',
                color: AppColors.warning,
                valueColor: AppColors.warning,
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Pengeluaran',
                valueText: formatRupiah(totalExpense),
                color: AppColors.info,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3. SLIDER LAYANAN UNGGULAN (selaras Web Service Carousel)
          if (_services.isNotEmpty) ...[
            _serviceCarousel(),
            const SizedBox(height: 20),
          ],

          // 4. KATEGORI LAYANAN BESAR: JASA AC & JASA GADGET (persis Web)
          _webCategoryBanner(
            icon: Icons.ac_unit_rounded,
            title: 'Jasa AC',
            subtitle: 'Lihat semua jenis layanan AC',
            colors: const [Color(0xFF2563EB), Color(0xFF60A5FA)],
            onTap: () => _openCatalog(category: 'AC'),
          ),
          const SizedBox(height: 10),
          _webCategoryBanner(
            icon: Icons.smartphone_rounded,
            title: 'Jasa Gadget',
            subtitle: 'Lihat semua jenis layanan gadget',
            colors: const [Color(0xFF7C3AED), Color(0xFFA78BFA)],
            onTap: () => _openCatalog(category: 'Gadget'),
          ),
          const SizedBox(height: 18),

          AiAssistantCard(
            onTap: _openChatbot,
          ),
          const SizedBox(height: 20),

          // BANNER TAGIHAN BELUM BAYAR (muncul jika ada)
          if (unpaidInvoices.isNotEmpty)
            _unpaidBanner(unpaidInvoices.length, unpaidInvoices
                .fold(0.0, (sum, inv) => sum + inv.remainingAmount)),
          if (pendingInvoices.isNotEmpty)
            _pendingBanner(pendingInvoices.length),
          if (unpaidInvoices.isNotEmpty || pendingInvoices.isNotEmpty)
            const SizedBox(height: 14),

          // 4. SECTION TAGIHAN BELUM LUNAS
          if (unpaidInvoices.isNotEmpty) ...[
            AppSectionHeader(
              title: 'Tagihan Belum Lunas',
              count: unpaidInvoices.length,
              actionLabel: 'Lihat Semua',
              onAction: () => setState(() => _selectedIndex = 3),
            ),
            const SizedBox(height: 8),
            ...unpaidInvoices.take(2).map((inv) => _homeInvoiceCard(inv)),
            const SizedBox(height: 20),
          ],

          // 5. TABEL PEMESANAN TERAKHIR (persis Web)
          _recentBookingsTableCard(),
          const SizedBox(height: 24),

          // 6. LAYANAN LAINNYA (persis Web)
          if (_services.isNotEmpty) ...[
            _otherServicesSection(),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  Widget _recentBookingsTableCard() {
    final recent = _bookings.take(5).toList();
    return Builder(
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.history_rounded,
                      size: 18, color: AppColors.blue400),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pemesanan Terakhir',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  if (_bookings.isNotEmpty)
                    InkWell(
                      onTap: () => setState(() => _selectedIndex = 2),
                      child: Text(
                        'Lihat Semua',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brandBlue(context),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.borderOf(context)),
            if (recent.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined,
                          size: 36, color: AppColors.textMutedOf(context)),
                      const SizedBox(height: 10),
                      Text(
                        'Anda belum membuat pemesanan.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _openOrderPage,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        child: const Text('Buat Pemesanan',
                            style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    _recentBookingRow(context, recent[i]),
                    if (i < recent.length - 1)
                      Divider(height: 1, color: AppColors.borderOf(context)),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _recentBookingRow(BuildContext context, Booking booking) {
    final techName = booking.technician?.name ?? '-';
    return InkWell(
      onTap: () => _showBookingDetailSheet(booking),
      child: Padding(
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                AppStatusBadge(status: booking.status),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: AppColors.textMutedOf(context),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    formatDate(booking.scheduledDate),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryOf(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  Icons.person_outline_rounded,
                  size: 14,
                  color: AppColors.textMutedOf(context),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    techName,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryOf(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 28,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 16,
                    color: AppColors.brandBlue(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _otherServicesSection() {
    return Builder(
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Layanan Lainnya',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context),
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          ..._services.take(6).map((service) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.build_rounded,
                      size: 19,
                      color: AppColors.blue400,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    service.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    service.description.isNotEmpty
                        ? service.description
                        : 'Layanan servis profesional terpercaya.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryOf(context),
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatRupiah(service.price),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: AppColors.textMutedOf(context),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${service.durationMinutes} min',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _openOrderPage(serviceId: service.id),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brandBlue(context),
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        minimumSize: const Size(0, 38),
                      ),
                      child: const Text(
                        'Pesan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  /// Banner merah: tagihan belum bayar sama sekali
  Widget _unpaidBanner(int count, double totalAmount) {
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = 3),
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
        onTap: () => setState(() => _selectedIndex = 3),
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

  /// Kartu statistik modern (selaras Web stats-card)
  Widget _statChip({
    required IconData icon,
    required String label,
    required String valueText,
    required Color color,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Builder(
        builder: (context) {
          final card = Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMutedOf(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        valueText,
                        style: TextStyle(
                          fontSize: valueText.length > 6 ? 15 : 22,
                          fontWeight: FontWeight.w800,
                          color: valueColor ?? AppColors.textPrimaryOf(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
              ],
            ),
          );
          if (onTap == null) return card;
          return InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: card,
          );
        },
      ),
    );
  }

  Widget _dueAlertBanner({
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }

  Widget _serviceCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 210,
          child: PageView.builder(
            itemCount: _services.length,
            onPageChanged: (index) => setState(() => _carouselIndex = index),
            itemBuilder: (context, index) {
              final service = _services[index];
              final isGadget = service.category.toLowerCase() == 'gadget';
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryDark, AppColors.primaryAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 14,
                      top: 28,
                      child: Icon(
                        isGadget
                            ? Icons.smartphone_rounded
                            : Icons.ac_unit_rounded,
                        size: 96,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                service.description.isNotEmpty
                                    ? service.description
                                    : 'Layanan servis profesional terpercaya.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.88),
                                  height: 1.4,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'HARGA',
                                        style: TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 0.8,
                                          color: Colors.white.withValues(alpha: 0.72),
                                        ),
                                      ),
                                      Text(
                                        formatRupiah(service.price),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    width: 1,
                                    height: 28,
                                    margin: const EdgeInsets.symmetric(horizontal: 18),
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'DURASI',
                                        style: TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 0.8,
                                          color: Colors.white.withValues(alpha: 0.72),
                                        ),
                                      ),
                                      Text(
                                        '${service.durationMinutes} mnt',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: () =>
                                    _openOrderPage(serviceId: service.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.calendar_today_rounded, size: 14),
                                label: const Text(
                                  'Pesan Sekarang',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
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
              );
            },
          ),
        ),
        if (_services.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_services.length, (i) {
              final active = i == _carouselIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primary
                      : AppColors.textMutedOf(context).withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _webCategoryBanner({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMutedOf(context),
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
    final totalCount = _bookings.length;
    final pendingCount = _bookings.where((b) => b.isPending).length;
    final confirmedCount =
        _bookings.where((b) => b.status.toLowerCase() == 'confirmed').length;
    final completedCount = _bookings.where((b) => b.isCompleted).length;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. HEADER PEMESANAN SAYA (persis Web)
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  color: AppColors.blue400,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Pemesanan Saya',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. 4 KARTU STATISTIK (persis Web)
          Row(
            children: [
              _statChip(
                icon: Icons.receipt_long_rounded,
                label: 'Total Pemesanan',
                valueText: '$totalCount',
                color: AppColors.primary,
                onTap: () {},
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.hourglass_bottom_rounded,
                label: 'Menunggu',
                valueText: '$pendingCount',
                color: AppColors.success,
                valueColor: AppColors.success,
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _statChip(
                icon: Icons.verified_outlined,
                label: 'Terkonfirmasi',
                valueText: '$confirmedCount',
                color: AppColors.info,
                onTap: () {},
              ),
              const SizedBox(width: 10),
              _statChip(
                icon: Icons.check_circle_outline_rounded,
                label: 'Selesai',
                valueText: '$completedCount',
                color: AppColors.success,
                valueColor: AppColors.success,
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 3. KARTU DAFTAR PEMESANAN + TOMBOL BUAT PEMESANAN BARU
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.list_alt_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Daftar Pemesanan',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _openOrderPage,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 15),
                        label: const Text(
                          'Buat Pemesanan Baru',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (_bookings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: AppEmptyState(
                      icon: Icons.event_busy_outlined,
                      title: 'Belum Ada Pemesanan',
                      description: 'Buat pemesanan layanan AC atau gadget pertama Anda.',
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _bookings.length,
                    separatorBuilder: (_, __) =>
                        Divider(height: 1, color: AppColors.borderOf(context)),
                    itemBuilder: (context, index) {
                      final booking = _bookings[index];
                      final techName = booking.technician?.name ?? '-';
                      final price = booking.totalPrice > 0
                          ? booking.totalPrice
                          : (booking.service?.price ?? 0);
                      final canCancel =
                          !booking.isCompleted && !booking.isCancelled;

                      return Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Baris 1: Nama Layanan + Status Badge
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                            const SizedBox(height: 8),

                            // Baris 2: Jadwal, Teknisi, Harga (tanpa geser samping)
                            Row(
                              children: [
                                Icon(Icons.calendar_today_outlined,
                                    size: 13,
                                    color: AppColors.textMutedOf(context)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    formatDate(booking.scheduledDate),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                ),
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
                            Row(
                              children: [
                                Icon(Icons.engineering_outlined,
                                    size: 14,
                                    color: AppColors.textMutedOf(context)),
                                const SizedBox(width: 6),
                                Text(
                                  'Teknisi: $techName',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Baris 3: Tombol Aksi (Lihat, Edit, Batalkan)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _tableActionButton(
                                  icon: Icons.visibility_outlined,
                                  label: 'Lihat',
                                  color: AppColors.brandBlue(context),
                                  onTap: () => _showBookingDetailSheet(booking),
                                ),
                                if (booking.isPending)
                                  _tableActionButton(
                                    icon: Icons.edit_outlined,
                                    label: 'Edit',
                                    color: AppColors.warning,
                                    onTap: () => _openEditBookingPage(booking),
                                  ),
                                if (canCancel)
                                  _tableActionButton(
                                    icon: Icons.cancel_outlined,
                                    label: 'Batalkan',
                                    color: AppColors.danger,
                                    onTap: () => _showCancelBookingDialog(booking),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. DUA KARTU INFO BAWAH: STATUS PEMESANAN & PANDUAN (persis Web)
          _bookingsInfoBox(
            title: 'Status Pemesanan',
            icon: Icons.info_outline_rounded,
            color: AppColors.info,
            items: const [
              'Pending: Menunggu konfirmasi dari teknisi',
              'Confirmed: Sudah dikonfirmasi, menunggu jadwal',
              'In Progress: Teknisi sedang melayani',
              'Completed: Layanan selesai',
              'Cancelled: Pemesanan dibatalkan',
            ],
          ),
          const SizedBox(height: 12),
          _bookingsInfoBox(
            title: 'Panduan',
            icon: Icons.check_circle_outline_rounded,
            color: AppColors.success,
            items: const [
              'Klik "Buat Pemesanan Baru" untuk membuat layanan baru',
              'Hanya bisa edit pemesanan dengan status Pending',
              'Setelah admin konfirmasi, Anda akan dapat invoice untuk pembayaran',
              'Pantau status pemesanan Anda di halaman ini',
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _tableActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookingsInfoBox({
    required String title,
    required IconData icon,
    required Color color,
    required List<String> items,
  }) {
    return Builder(
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: color, fontSize: 13)),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: color.withValues(alpha: 0.92),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBookingDetailSheet(Booking booking) {
    final price = booking.totalPrice > 0
        ? booking.totalPrice
        : (booking.service?.price ?? 0);
    final Invoice? invoice = _invoices
        .cast<Invoice?>()
        .firstWhere((inv) => inv?.bookingId == booking.id, orElse: () => null);
    final canCancel = !booking.isCompleted && !booking.isCancelled;

    final statusLower = booking.status.toLowerCase();
    int activeStep = 0;
    if (statusLower == 'confirmed') activeStep = 1;
    if (statusLower == 'in_progress' || statusLower == 'en_route') activeStep = 2;
    if (statusLower == 'completed') activeStep = 3;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          backgroundColor: AppColors.bg(pageContext),
          appBar: AppBar(
            titleSpacing: 0,
            title: const JasakuBrandLogo(),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            children: [
              // 1. HEADER DETAIL PEMESANAN #ID (persis Web)
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: AppColors.blue400,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Detail Pemesanan #${booking.id}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(pageContext),
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. KARTU INFORMASI PEMESANAN (persis Web)
              _detailSectionCard(
                context: pageContext,
                icon: Icons.info_outline_rounded,
                title: 'Informasi Pemesanan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _detailField(
                            pageContext,
                            'ID Pemesanan',
                            '#${booking.id}',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _detailField(
                            pageContext,
                            'Tanggal Jadwal',
                            formatDate(booking.scheduledDate),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _detailField(
                            pageContext,
                            'Layanan',
                            booking.service?.name ?? 'Layanan Servis',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _detailField(
                            pageContext,
                            'Teknisi',
                            booking.technician?.name ?? '-',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _detailField(
                            pageContext,
                            'Harga',
                            formatRupiah(price),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMutedOf(pageContext),
                                ),
                              ),
                              const SizedBox(height: 4),
                              AppStatusBadge(status: booking.status),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (booking.serviceLocation.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _detailField(
                        pageContext,
                        'Lokasi Servis',
                        booking.serviceLocation,
                      ),
                    ],
                    if (booking.notes.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _detailField(
                        pageContext,
                        'Catatan',
                        booking.notes,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. KARTU DETAIL LAYANAN (persis Web)
              _detailSectionCard(
                context: pageContext,
                icon: Icons.build_rounded,
                title: 'Detail Layanan',
                child: Text(
                  (booking.service?.description.isNotEmpty ?? false)
                      ? booking.service!.description
                      : 'Layanan servis profesional oleh teknisi terpercaya JASAKU.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondaryOf(pageContext),
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3b. KARTU RATING TEKNISI (persis Gambar 2)
              if (booking.hasRating) ...[
                _detailSectionCard(
                  context: pageContext,
                  icon: Icons.star_outline_rounded,
                  title: 'Rating Teknisi',
                  child: Builder(
                    builder: (ctx) {
                      final score = (int.tryParse(
                                  '${booking.rating?['rating'] ?? 5}') ??
                              5)
                          .clamp(1, 5);
                      final review =
                          booking.rating?['review']?.toString() ?? '';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ...List.generate(
                                5,
                                (idx) => Icon(
                                  idx < score
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 20,
                                  color: const Color(0xFFFACC15),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '($score/5)',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondaryOf(ctx),
                                ),
                              ),
                            ],
                          ),
                          if (review.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              review,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondaryOf(ctx),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 4. KARTU INVOICE (persis Web)
              if (invoice != null) ...[
                _detailSectionCard(
                  context: pageContext,
                  icon: Icons.receipt_long_rounded,
                  title: 'Invoice',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _detailField(
                              pageContext,
                              'Nomor Invoice:',
                              invoice.invoiceNumber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _detailField(
                              pageContext,
                              'Total:',
                              formatRupiah(invoice.total),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Status Pembayaran:',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMutedOf(pageContext),
                                ),
                              ),
                              const SizedBox(height: 4),
                              AppStatusBadge(
                                status: invoice.hasPendingPayment
                                    ? 'pending'
                                    : invoice.status,
                                isInvoice: true,
                              ),
                            ],
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.of(pageContext).push(
                                MaterialPageRoute(
                                  builder: (_) => InvoiceDetailScreen(
                                    invoice: invoice,
                                    customer: _user,
                                    booking: booking,
                                    onPay: () =>
                                        _openCheckoutScreen(invoice, booking),
                                    onBackToDashboard: () {
                                      Navigator.of(pageContext).pop();
                                      setState(() => _selectedIndex = 0);
                                    },
                                  ),
                                ),
                              );
                            },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 38),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            icon:
                                const Icon(Icons.visibility_outlined, size: 15),
                            label: const Text(
                              'Lihat Invoice',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 5. KARTU STATUS PEMESANAN TIMELINE (persis Web)
              _detailSectionCard(
                context: pageContext,
                icon: Icons.hourglass_bottom_rounded,
                title: 'Status Pemesanan',
                child: Column(
                  children: [
                    _timelineStep(
                      pageContext,
                      title: 'Pending',
                      subtitle: 'Menunggu konfirmasi',
                      isActive: activeStep >= 0 && !booking.isCancelled,
                      isLast: false,
                    ),
                    _timelineStep(
                      pageContext,
                      title: 'Confirmed',
                      subtitle: 'Sudah dikonfirmasi',
                      isActive: activeStep >= 1 && !booking.isCancelled,
                      isLast: false,
                    ),
                    _timelineStep(
                      pageContext,
                      title: 'In Progress',
                      subtitle: 'Layanan sedang berlangsung',
                      isActive: activeStep >= 2 && !booking.isCancelled,
                      isLast: false,
                    ),
                    _timelineStep(
                      pageContext,
                      title: 'Completed',
                      subtitle: 'Layanan selesai',
                      isActive: activeStep >= 3 && !booking.isCancelled,
                      isLast: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 6. KARTU AKSI (persis Web)
              _detailSectionCard(
                context: pageContext,
                icon: Icons.build_outlined,
                title: 'Aksi',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (booking.isPending) ...[
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(pageContext);
                          _openEditBookingPage(booking);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.warning,
                          foregroundColor: Colors.black87,
                          minimumSize: const Size(double.infinity, 44),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text(
                          'Edit Pemesanan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (canCancel) ...[
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(pageContext);
                          _showCancelBookingDialog(booking);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 44),
                        ),
                        icon: const Icon(Icons.cancel_outlined, size: 17),
                        label: const Text(
                          'Batalkan Pemesanan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (invoice != null && !invoice.isPaid) ...[
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(pageContext);
                          _openCheckoutScreen(invoice, booking);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 44),
                        ),
                        icon: const Icon(Icons.payments_outlined, size: 17),
                        label: const Text(
                          'Bayar Invoice',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (booking.isCompleted) ...[
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(pageContext);
                          _showRatingDialog(booking);
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 44),
                        ),
                        icon: const Icon(Icons.star_rounded, size: 17),
                        label: Text(
                          booking.hasRating ? 'Ubah Rating' : 'Beri Rating',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(pageContext),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 17),
                      label: const Text('Kembali'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailSectionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 18, color: AppColors.blue400),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.borderOf(context)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _detailField(BuildContext context, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: AppColors.textMutedOf(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
      ],
    );
  }

  Widget _timelineStep(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isActive,
    required bool isLast,
  }) {
    final dotColor = isActive ? AppColors.success : AppColors.textMutedOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: AppColors.borderOf(context),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _invoicesPage() {
    const pageSize = 10;
    final total = _invoices.length;
    final totalPages = total == 0 ? 1 : (total / pageSize).ceil();
    final currentPage = _invoicePage.clamp(1, totalPages);
    final startIdx = (currentPage - 1) * pageSize;
    final endIdx = (startIdx + pageSize).clamp(0, total);
    final pageItems = total == 0 ? <Invoice>[] : _invoices.sublist(startIdx, endIdx);

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // Header: Daftar Invoice (persis Web)
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_long_rounded,
                    color: AppColors.blue400, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Daftar Invoice',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Card utama: Invoice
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
                      const Icon(Icons.receipt_long_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Invoice',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (_invoices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: AppEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Tidak Ada Invoice',
                      description:
                          'Semua tagihan layanan Anda akan muncul di sini.',
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < pageItems.length; i++) ...[
                        _invoiceCard(pageItems[i]),
                        if (i < pageItems.length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),

          // Pagination bar (persis Web: Showing X to Y of Z results + < 1 2 ... >)
          if (_invoices.isNotEmpty) ...[
            const SizedBox(height: 16),
            _invoicePaginationBar(
              start: startIdx + 1,
              end: endIdx,
              total: total,
              currentPage: currentPage,
              totalPages: totalPages,
            ),
          ],
        ],
      ),
    );
  }

  Widget _invoicePaginationBar({
    required int start,
    required int end,
    required int total,
    required int currentPage,
    required int totalPages,
  }) {
    final pages = <int>[];
    final windowStart = (currentPage - 2).clamp(1, totalPages);
    final windowEnd = (windowStart + 4).clamp(1, totalPages);
    for (var p = windowStart; p <= windowEnd; p++) {
      pages.add(p);
    }

    Widget pageBtn({
      required Widget child,
      required VoidCallback? onTap,
      bool isActive = false,
    }) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primary
                : AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? AppColors.primary
                  : AppColors.borderOf(context),
            ),
          ),
          child: child,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Showing $start to $end of $total results',
          style: TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        if (totalPages > 1) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              pageBtn(
                onTap: currentPage > 1
                    ? () => setState(() => _invoicePage = currentPage - 1)
                    : null,
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: currentPage > 1
                      ? AppColors.textPrimaryOf(context)
                      : AppColors.textMutedOf(context),
                ),
              ),
              for (final p in pages)
                pageBtn(
                  isActive: p == currentPage,
                  onTap: () => setState(() => _invoicePage = p),
                  child: Text(
                    '$p',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p == currentPage
                          ? Colors.white
                          : AppColors.textSecondaryOf(context),
                    ),
                  ),
                ),
              pageBtn(
                onTap: currentPage < totalPages
                    ? () => setState(() => _invoicePage = currentPage + 1)
                    : null,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: currentPage < totalPages
                      ? AppColors.textPrimaryOf(context)
                      : AppColors.textMutedOf(context),
                ),
              ),
            ],
          ),
        ],
      ],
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
        ? service['name']?.toString() ?? '-'
        : '-';
    final customer = invoice.booking?['customer'];
    final customerName = customer is Map
        ? customer['name']?.toString() ?? _user.name
        : _user.name;
    final dateText = formatDate(invoice.createdAt ?? invoice.dueDate);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Baris 1: Nomor Invoice + Status Badge
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice.invoiceNumber,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppStatusBadge(
                status:
                    invoice.hasPendingPayment ? 'pending' : invoice.status,
                isInvoice: true,
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Baris 2: Pelanggan & Layanan
          Text(
            '$customerName  •  $serviceName',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondaryOf(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),

          // Baris 3: Total + Tanggal + Tombol Aksi
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatRupiah(invoice.total),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateText,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  final matchedBooking = _bookings
                      .where((b) => b.id == invoice.bookingId)
                      .cast<Booking?>()
                      .firstOrNull;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailScreen(
                        invoice: invoice,
                        customer: _user,
                        booking: matchedBooking,
                        onPay: () =>
                            _openCheckoutScreen(invoice, matchedBooking),
                        onBackToDashboard: () =>
                            setState(() => _selectedIndex = 0),
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 34,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Icon(
                    Icons.visibility_outlined,
                    size: 16,
                    color: AppColors.brandBlue(context),
                  ),
                ),
              ),
              if (!invoice.isPaid && !invoice.hasPendingPayment) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    final matchedBooking = _bookings
                        .where((b) => b.id == invoice.bookingId)
                        .cast<Booking?>()
                        .firstOrNull;
                    _openCheckoutScreen(invoice, matchedBooking);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Bayar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openCheckoutScreen(Invoice invoice, Booking? booking) async {
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PaymentCheckoutScreen(
          invoice: invoice,
          booking: booking,
        ),
      ),
    );
    if (paid == true && mounted) {
      _loadData();
    }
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

  Future<void> _openEditBookingPage(Booking booking) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _EditBookingScreen(booking: booking),
      ),
    );
    if (updated == true && mounted) {
      await _loadData();
      _showSuccess('Pemesanan #${booking.id} berhasil diperbarui.');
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
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. KARTU HEADER PROFIL (klik untuk lihat Identitas Pelanggan)
          InkWell(
            onTap: _showCustomerIdentitySheet,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderOf(context)),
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
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: 0.25),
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
                            Text(
                              _user.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimaryOf(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _user.email,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Pelanggan',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brandBlue(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMutedOf(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: AppColors.borderOf(context)),
                  const SizedBox(height: 14),
                  _profileInfoTile(
                    icon: Icons.phone_outlined,
                    title: 'Nomor Telepon',
                    value:
                        _user.phone.isEmpty ? 'Belum ditambahkan' : _user.phone,
                  ),
                  const SizedBox(height: 10),
                  _profileInfoTile(
                    icon: Icons.location_on_outlined,
                    title: 'Alamat Servis Utama',
                    value: _user.address.isEmpty
                        ? 'Belum ditambahkan'
                        : _user.address,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 3. MENU PENGATURAN AKUN (persis Web: Edit Profil, Ubah Email, Ubah Password)
          Text(
            'Pengaturan Akun',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.cardOf(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                children: [
                  _profileActionTile(
                    icon: Icons.person_outline_rounded,
                    title: 'Edit Profil',
                    subtitle: 'Perbarui data diri dan alamat layanan Anda',
                    color: AppColors.primary,
                    onTap: _openEditProfileScreen,
                  ),
                  Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.borderOf(context)),
                  _profileActionTile(
                    icon: Icons.mail_outline_rounded,
                    title: 'Ubah Email',
                    subtitle: 'Perbarui alamat email akun Anda',
                    color: AppColors.info,
                    onTap: _openEditEmailScreen,
                  ),
                  Divider(
                      height: 1,
                      indent: 56,
                      color: AppColors.borderOf(context)),
                  _profileActionTile(
                    icon: Icons.vpn_key_outlined,
                    title: 'Ubah Password',
                    subtitle: 'Perbarui password akun Anda untuk keamanan',
                    color: const Color(0xFF7C3AED),
                    onTap: _openEditPasswordScreen,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 4. TOMBOL KELUAR AKUN
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                backgroundColor: AppColors.danger.withValues(alpha: 0.10),
                side: BorderSide(
                    color: AppColors.danger.withValues(alpha: 0.35)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Logout',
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
    return Builder(
      builder: (context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.textSecondaryOf(context)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMutedOf(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
              fontSize: 12, color: AppColors.textSecondaryOf(context)),
        ),
        trailing: Icon(Icons.chevron_right,
            size: 20, color: AppColors.textMutedOf(context)),
      ),
    );
  }

  Future<void> _openEditProfileScreen() async {
    final updatedUser = await Navigator.of(context).push<User>(
      MaterialPageRoute(
        builder: (_) => _EditProfileScreen(user: _user),
      ),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  Future<void> _openEditEmailScreen() async {
    final updatedUser = await Navigator.of(context).push<User>(
      MaterialPageRoute(
        builder: (_) => _EditEmailScreen(user: _user),
      ),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  Future<void> _openEditPasswordScreen() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChangePasswordScreen(email: _user.email),
      ),
    );
  }

  void _showCustomerIdentitySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        Widget item(IconData icon, String label, String val) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(sheetCtx),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon,
                      size: 18, color: AppColors.textSecondaryOf(sheetCtx)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMutedOf(sheetCtx),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        val,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimaryOf(sheetCtx),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                    const Icon(Icons.badge_outlined,
                        color: AppColors.blue400, size: 22),
                    const SizedBox(width: 10),
                    Text(
                      'Identitas Pelanggan',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(sheetCtx),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderOf(sheetCtx)),
                const SizedBox(height: 6),
                item(Icons.person_outline_rounded, 'Nama Lengkap', _user.name),
                item(Icons.mail_outline_rounded, 'Email', _user.email),
                item(
                  Icons.phone_outlined,
                  'Nomor Telepon',
                  _user.phone.isEmpty ? 'Belum ditambahkan' : _user.phone,
                ),
                item(
                  Icons.location_on_outlined,
                  'Alamat',
                  _user.address.isEmpty ? 'Belum ditambahkan' : _user.address,
                ),
                item(
                  Icons.location_city_outlined,
                  'Kota',
                  _user.city.isEmpty ? 'Belum ditambahkan' : _user.city,
                ),
                item(
                  Icons.markunread_mailbox_outlined,
                  'Kode Pos',
                  _user.postalCode.isEmpty
                      ? 'Belum ditambahkan'
                      : _user.postalCode,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetCtx).pop();
                          _openEditProfileScreen();
                        },
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit Profil'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          foregroundColor:
                              AppColors.textSecondaryOf(sheetCtx),
                          side: BorderSide(color: AppColors.borderOf(sheetCtx)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Tutup'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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

class _EditBookingScreen extends StatefulWidget {
  final Booking booking;

  const _EditBookingScreen({required this.booking});

  @override
  State<_EditBookingScreen> createState() => _EditBookingScreenState();
}

class _EditBookingScreenState extends State<_EditBookingScreen> {
  final _notesController = TextEditingController();
  bool _isLoading = true;
  bool _isSubmitting = false;

  List<ServiceItem> _services = [];
  List<Technician> _technicians = [];
  String _selectedCategory = 'AC';
  ServiceItem? _selectedService;
  Technician? _selectedTechnician;
  DateTime _selectedDate = DateTime.now().add(const Duration(hours: 1));

  @override
  void initState() {
    super.initState();
    _notesController.text = widget.booking.notes;
    if (widget.booking.scheduledDate != null) {
      _selectedDate = widget.booking.scheduledDate!;
    }
    final currentCat = widget.booking.service?.category.trim() ?? '';
    _selectedCategory =
        currentCat.toLowerCase() == 'gadget' ? 'Gadget' : 'AC';
    _loadData();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.getServices(),
        ApiService.getTechnicians(),
      ]);
      if (!mounted) return;
      final services = results[0] as List<ServiceItem>;
      final technicians = results[1] as List<Technician>;

      ServiceItem? initialService;
      if (widget.booking.service != null) {
        initialService = services
            .cast<ServiceItem?>()
            .firstWhere((s) => s?.id == widget.booking.service!.id,
                orElse: () => null);
      }

      Technician? initialTech;
      if (widget.booking.technician != null) {
        initialTech = technicians
            .cast<Technician?>()
            .firstWhere((t) => t?.id == widget.booking.technician!.id,
                orElse: () => null);
      }

      setState(() {
        _services = services;
        _technicians = technicians;
        _selectedService = initialService;
        _selectedTechnician = initialTech;
        if (initialService != null &&
            initialService.category.trim().toLowerCase() == 'gadget') {
          _selectedCategory = 'Gadget';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }

  List<ServiceItem> get _filteredServices {
    return _services.where((s) {
      final cat = s.category.trim().isEmpty ? 'AC' : s.category.trim();
      return cat.toLowerCase() == _selectedCategory.toLowerCase();
    }).toList();
  }

  List<Technician> get _filteredTechnicians {
    final matched = _technicians.where((t) {
      return t.specialization
          .toLowerCase()
          .contains(_selectedCategory.toLowerCase());
    }).toList();
    return matched.isNotEmpty ? matched : _technicians;
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now) ? now : _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _selectedDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_selectedService == null) {
      _showError('Silakan pilih layanan terlebih dahulu.');
      return;
    }
    if (_selectedDate.isBefore(DateTime.now().add(const Duration(minutes: 30)))) {
      _showError('Jadwal servis minimal 30 menit dari waktu saat ini.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ApiService.updateBooking(
        bookingId: widget.booking.id,
        serviceId: _selectedService!.id,
        technicianId: _selectedTechnician?.id,
        scheduledDate: _selectedDate,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewPrice = _selectedService?.price ??
        (widget.booking.totalPrice > 0
            ? widget.booking.totalPrice
            : (widget.booking.service?.price ?? 0));

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(AppColors.primary),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              children: [
                // 1. HEADER EDIT PEMESANAN #ID (persis Web)
                Row(
                  children: [
                    const Icon(Icons.edit_outlined,
                        size: 24, color: AppColors.blue400),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Edit Pemesanan #${widget.booking.id}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // 2. KARTU FORM EDIT PEMESANAN (persis Web)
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Text(
                          'Form Edit Pemesanan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      Divider(height: 1, color: AppColors.borderOf(context)),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _editFieldLabel('PILIH KATEGORI JASA', required: true),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedCategory,
                              isExpanded: true,
                              items: const [
                                DropdownMenuItem(
                                    value: 'AC', child: Text('Jasa AC')),
                                DropdownMenuItem(
                                    value: 'Gadget', child: Text('Jasa Gadget')),
                              ],
                              onChanged: (val) {
                                if (val == null) return;
                                setState(() {
                                  _selectedCategory = val;
                                  _selectedService = null;
                                  _selectedTechnician = null;
                                });
                              },
                            ),
                            const SizedBox(height: 18),

                            _editFieldLabel('PILIH LAYANAN', required: true),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<ServiceItem?>(
                              initialValue: _filteredServices
                                      .any((s) => s.id == _selectedService?.id)
                                  ? _selectedService
                                  : null,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem<ServiceItem?>(
                                  value: null,
                                  child: Text('-- Pilih Layanan --'),
                                ),
                                ..._filteredServices.map(
                                  (s) => DropdownMenuItem<ServiceItem?>(
                                    value: s,
                                    child: Text(
                                      s.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) =>
                                  setState(() => _selectedService = val),
                            ),

                            // Preview Box Layanan (persis Web berbingkai cyan)
                            if (_selectedService != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.info.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.info.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedService!.name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF67E8F9),
                                      ),
                                    ),
                                    if (_selectedService!
                                        .description.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        _selectedService!.description,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.info
                                              .withValues(alpha: 0.9),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Text(
                                      'Harga: ${formatRupiah(_selectedService!.price)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF67E8F9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),

                            _editFieldLabel('PILIH TEKNISI (OPSIONAL)'),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<Technician?>(
                              initialValue: _filteredTechnicians.any(
                                      (t) => t.id == _selectedTechnician?.id)
                                  ? _selectedTechnician
                                  : null,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem<Technician?>(
                                  value: null,
                                  child: Text('-- Biarkan Admin Menugaskan --'),
                                ),
                                ..._filteredTechnicians.map(
                                  (t) => DropdownMenuItem<Technician?>(
                                    value: t,
                                    child: Text(
                                      '${t.name} (${t.specialization.isEmpty ? 'Umum' : t.specialization})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) =>
                                  setState(() => _selectedTechnician = val),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Jika tidak memilih, admin akan menugaskan teknisi yang tersedia',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 18),

                            _editFieldLabel('TANGGAL & WAKTU JADWAL',
                                required: true),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _pickDateTime,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 14),
                                decoration: BoxDecoration(
                                  color: AppColors.cardOf(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: AppColors.borderOf(context)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        formatDate(_selectedDate),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Pilih tanggal dan waktu kapan Anda ingin layanan dilakukan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 18),

                            _editFieldLabel(
                                'CATATAN ATAU PERMINTAAN KHUSUS (OPSIONAL)'),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _notesController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText:
                                    'Contoh: AC terdapat bocor, bising saat dihidupkan, dll...',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Berikan informasi tambahan untuk membantu teknisi mempersiapkan perlengkapan',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMutedOf(context),
                              ),
                            ),
                            const SizedBox(height: 22),

                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: OutlinedButton.icon(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => Navigator.pop(context),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 42),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                    ),
                                    icon: const Icon(Icons.arrow_back_rounded,
                                        size: 16),
                                    label: const Text(
                                      'Kembali',
                                      style: TextStyle(fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: FilledButton.icon(
                                    onPressed: _isSubmitting ? null : _save,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.warning,
                                      foregroundColor: Colors.black87,
                                      minimumSize: const Size(0, 42),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                    ),
                                    icon: _isSubmitting
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation(
                                                  Colors.black87),
                                            ),
                                          )
                                        : const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 16),
                                    label: Text(
                                      _isSubmitting
                                          ? 'Menyimpan...'
                                          : 'Simpan Perubahan',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      overflow: TextOverflow.ellipsis,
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
                ),
                const SizedBox(height: 18),

                // 3. KARTU DETAIL PEMESANAN (persis Web kanan atas)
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                size: 18, color: AppColors.blue400),
                            const SizedBox(width: 8),
                            Text(
                              'Detail Pemesanan',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: AppColors.borderOf(context)),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ID Pemesanan:',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMutedOf(context))),
                            const SizedBox(height: 3),
                            Text('#${widget.booking.id}',
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context))),
                            Divider(height: 22, color: AppColors.borderOf(context)),
                            Text('Status:',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMutedOf(context))),
                            const SizedBox(height: 5),
                            AppStatusBadge(status: widget.booking.status),
                            Divider(height: 22, color: AppColors.borderOf(context)),
                            Text('Harga Saat Ini:',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMutedOf(context))),
                            const SizedBox(height: 3),
                            Text(formatRupiah(previewPrice),
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4. KOTAK CATATAN CYAN (persis Web kanan bawah)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.info.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '📝 Catatan: Anda dapat mengubah layanan, teknisi, tanggal, dan waktu pemesanan selama status masih Pending.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.info.withValues(alpha: 0.95),
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _editFieldLabel(String text, {bool required = false}) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: AppColors.textSecondaryOf(context),
        ),
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// EDIT PROFIL CUSTOMER — Persis Web JASAKU
// ============================================================================
class _EditProfileScreen extends StatefulWidget {
  final User user;
  const _EditProfileScreen({required this.user});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _postalCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _phoneCtrl = TextEditingController(text: widget.user.phone);
    _addressCtrl = TextEditingController(text: widget.user.address);
    _cityCtrl = TextEditingController(text: widget.user.city);
    _postalCtrl = TextEditingController(text: widget.user.postalCode);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _postalCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ApiService.updateProfile(
        name: _nameCtrl.text,
        email: widget.user.email,
        phone: _phoneCtrl.text,
        address: _addressCtrl.text,
        city: _cityCtrl.text,
        postalCode: _postalCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _inputDeco(BuildContext context, String hint) =>
      InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(fontSize: 13.5, color: AppColors.textMutedOf(context)),
        filled: true,
        fillColor: AppColors.surfaceOf(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.brandBlue(context)),
        ),
      );

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: AppColors.textSecondaryOf(context),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.account_circle_outlined,
                      color: AppColors.blue400, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Edit Profil Customer',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Perbarui data diri dan alamat layanan Anda',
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
                  _label(context, 'NAMA LENGKAP'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameCtrl,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _inputDeco(context, 'Nama lengkap Anda'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'NOMOR TELEPON'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _inputDeco(context, '08xxxxxxxxxx'),
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'ALAMAT'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _addressCtrl,
                    maxLines: 3,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _inputDeco(context, 'Alamat lengkap Anda'),
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'KOTA'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _cityCtrl,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _inputDeco(context, 'Nama kota'),
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'KODE POS'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _postalCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _inputDeco(context, 'Kode pos'),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Simpan Perubahan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: AppColors.textSecondaryOf(context),
                            side:
                                BorderSide(color: AppColors.borderOf(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Kembali'),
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
    );
  }
}

// ============================================================================
// UBAH EMAIL — Persis Web JASAKU
// ============================================================================
class _EditEmailScreen extends StatefulWidget {
  final User user;
  const _EditEmailScreen({required this.user});

  @override
  State<_EditEmailScreen> createState() => _EditEmailScreenState();
}

class _EditEmailScreenState extends State<_EditEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ApiService.updateEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Icon(Icons.mail_outline_rounded,
                    color: AppColors.blue400, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Ubah Email',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Form Card
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.mail_outline_rounded,
                            size: 18, color: AppColors.blue400),
                        const SizedBox(width: 8),
                        Text(
                          'Ubah Email',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: AppColors.borderOf(context)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Banner Email Saat Ini (Cyan)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.info.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  size: 18, color: AppColors.info),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Email saat ini: ${widget.user.email}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.isDark(context)
                                        ? const Color(0xFF67E8F9)
                                        : const Color(0xFF0E7490),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: AppColors.textSecondaryOf(context),
                            ),
                            children: const [
                              TextSpan(text: 'EMAIL BARU'),
                              TextSpan(
                                  text: ' *',
                                  style: TextStyle(color: AppColors.danger)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimaryOf(context)),
                          decoration: InputDecoration(
                            hintText: 'contoh@email.com',
                            filled: true,
                            fillColor: AppColors.surfaceOf(context),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Email baru wajib diisi';
                            }
                            if (!v.contains('@')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: AppColors.textSecondaryOf(context),
                            ),
                            children: const [
                              TextSpan(text: 'KONFIRMASI PASSWORD'),
                              TextSpan(
                                  text: ' *',
                                  style: TextStyle(color: AppColors.danger)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscure,
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimaryOf(context)),
                          decoration: InputDecoration(
                            hintText: 'Masukkan password Anda',
                            filled: true,
                            fillColor: AppColors.surfaceOf(context),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Password konfirmasi wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kami butuh password untuk konfirmasi perubahan.',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context)),
                        ),
                        const SizedBox(height: 18),

                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: ElevatedButton.icon(
                                onPressed: _isSaving ? null : _submit,
                                icon: const Icon(Icons.check_circle_outline,
                                    size: 16),
                                label: Text(
                                  _isSaving ? 'Menyimpan...' : 'Ubah Email',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 42),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back_rounded,
                                    size: 16),
                                label: const Text('Kembali'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  foregroundColor:
                                      AppColors.textSecondaryOf(context),
                                  side: BorderSide(
                                      color: AppColors.borderOf(context)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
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
            ),
            const SizedBox(height: 16),

            // Card Tips Keamanan (persis Web kanan)
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_outlined,
                            size: 18, color: AppColors.blue400),
                        const SizedBox(width: 8),
                        Text(
                          'Tips Keamanan',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: AppColors.borderOf(context)),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _securityTip(context, 'Email Unik',
                            'Email yang Anda masukkan tidak boleh sudah digunakan.'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Konfirmasi Password',
                            'Masukkan password Anda untuk keamanan tambahan.'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Email Valid',
                            'Pastikan email format benar (contoh: user@example.com).'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Update Immediate',
                            'Perubahan email langsung berlaku setelah dikonfirmasi.'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _securityTip(BuildContext context, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_circle_outline_rounded,
              size: 16, color: AppColors.success),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// UBAH PASSWORD — Persis Web JASAKU
// ============================================================================
class _EditPasswordScreen extends StatefulWidget {
  const _EditPasswordScreen();

  @override
  State<_EditPasswordScreen> createState() => _EditPasswordScreenState();
}

class _EditPasswordScreenState extends State<_EditPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ApiService.updatePassword(_currentCtrl.text, _newCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _pwdDeco(
          BuildContext context, bool obscure, VoidCallback toggle) =>
      InputDecoration(
        filled: true,
        fillColor: AppColors.surfaceOf(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        suffixIcon: IconButton(
          icon: Icon(obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: toggle,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
      );

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: AppColors.textSecondaryOf(context),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.vpn_key_outlined,
                      color: AppColors.blue400, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ubah Password',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Perbarui password akun Anda untuk keamanan',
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
                  _label(context, 'PASSWORD SAAT INI'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _currentCtrl,
                    obscureText: _obscureCurrent,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(context, _obscureCurrent,
                        () => setState(() => _obscureCurrent = !_obscureCurrent)),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Password saat ini wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'PASSWORD BARU'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _newCtrl,
                    obscureText: _obscureNew,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(context, _obscureNew,
                        () => setState(() => _obscureNew = !_obscureNew)),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Password baru wajib diisi';
                      }
                      if (v.length < 8) return 'Minimal 8 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'KONFIRMASI PASSWORD BARU'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _confirmCtrl,
                    obscureText: _obscureConfirm,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(
                        context,
                        _obscureConfirm,
                        () => setState(
                            () => _obscureConfirm = !_obscureConfirm)),
                    validator: (v) {
                      if (v != _newCtrl.text) {
                        return 'Konfirmasi password tidak cocok';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Simpan Password',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: AppColors.textSecondaryOf(context),
                            side:
                                BorderSide(color: AppColors.borderOf(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Kembali'),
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
    );
  }
}
