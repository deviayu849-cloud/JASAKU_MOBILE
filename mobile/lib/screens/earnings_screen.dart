import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../utils/formatters.dart';
import '../widgets/app_status_badge.dart';
import 'booking_detail_screen.dart';

class EarningsScreen extends StatelessWidget {
  final List<Booking> bookings;

  const EarningsScreen({super.key, required this.bookings});

  double _amountFor(Booking b) {
    final invTotal = double.tryParse('${b.invoice?['total'] ?? ''}');
    if (invTotal != null && invTotal > 0) return invTotal;
    return b.service?.price ?? b.totalPrice;
  }

  String _monthNameId(int month) {
    const months = [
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
    return months[(month - 1).clamp(0, 11)];
  }

  String _shortMonthId(int month) {
    const months = [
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
    return months[(month - 1).clamp(0, 11)];
  }

  @override
  Widget build(BuildContext context) {
    final completedBookings = bookings.where((b) => b.isCompleted).toList();
    final now = DateTime.now();

    // Awal minggu (Senin) dan akhir minggu (Minggu)
    final startOfWeek = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    double totalEarnings = 0;
    double weeklyEarnings = 0;
    int weeklyCount = 0;
    double monthlyEarnings = 0;
    int monthlyCount = 0;
    double yearlyEarnings = 0;
    int yearlyCount = 0;

    for (final b in completedBookings) {
      final amount = _amountFor(b);
      totalEarnings += amount;
      final d = b.scheduledDate;
      if (d != null) {
        final dateOnly = DateTime(d.year, d.month, d.day);
        if (!dateOnly.isBefore(startOfWeek) && !dateOnly.isAfter(endOfWeek)) {
          weeklyEarnings += amount;
          weeklyCount++;
        }
        if (d.year == now.year && d.month == now.month) {
          monthlyEarnings += amount;
          monthlyCount++;
        }
        if (d.year == now.year) {
          yearlyEarnings += amount;
          yearlyCount++;
        }
      }
    }

    final averagePerJob = completedBookings.isNotEmpty
        ? totalEarnings / completedBookings.length
        : 0.0;

    double pendingPayments = 0;
    for (final b in bookings) {
      final invStatus = (b.invoice?['status']?.toString() ?? '').toLowerCase();
      if (invStatus.isNotEmpty &&
          invStatus != 'paid' &&
          invStatus != 'cancelled') {
        pendingPayments += _amountFor(b);
      }
    }

    final weekRange =
        '${startOfWeek.day.toString().padLeft(2, '0')} ${_shortMonthId(startOfWeek.month)} - ${endOfWeek.day.toString().padLeft(2, '0')} ${_shortMonthId(endOfWeek.month)} ${endOfWeek.year}';

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. HEADER: Penghasilan (persis Web)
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
                  Icons.account_balance_wallet_outlined,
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
                      'Penghasilan',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      'Ringkasan pendapatan dari pekerjaan yang telah selesai.',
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

          // 2. 4 KARTU STATISTIK (persis Web)
          Row(
            children: [
              Expanded(
                child: _statBox(
                  context,
                  label: 'Total penghasilan',
                  value: formatRupiah(totalEarnings),
                  valueColor: AppColors.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  context,
                  label: 'Rata-rata per pekerjaan',
                  value: formatRupiah(averagePerJob),
                  valueColor: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  context,
                  label: 'Penghasilan bulan ini',
                  value: formatRupiah(monthlyEarnings),
                  valueColor: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                  context,
                  label: 'Pembayaran tertunda',
                  value: formatRupiah(pendingPayments),
                  valueColor: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 3. CARD PENDAPATAN PER PERIODE (persis Web)
          Container(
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
                    const Icon(Icons.calendar_view_week_rounded,
                        size: 18, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pendapatan Per Periode',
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
                _periodCard(
                  context,
                  label: 'MINGGU INI',
                  value: formatRupiah(weeklyEarnings),
                  subtitle: '$weeklyCount pekerjaan selesai • $weekRange',
                  accentColor: const Color(0xFF06B6D4),
                  icon: Icons.date_range_rounded,
                ),
                const SizedBox(height: 10),
                _periodCard(
                  context,
                  label: 'BULAN INI',
                  value: formatRupiah(monthlyEarnings),
                  subtitle:
                      '$monthlyCount pekerjaan selesai • ${_monthNameId(now.month)} ${now.year}',
                  accentColor: AppColors.primary,
                  icon: Icons.calendar_month_rounded,
                ),
                const SizedBox(height: 10),
                _periodCard(
                  context,
                  label: 'TAHUN INI',
                  value: formatRupiah(yearlyEarnings),
                  subtitle: '$yearlyCount pekerjaan selesai • Tahun ${now.year}',
                  accentColor: AppColors.success,
                  icon: Icons.bar_chart_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. CARD PEKERJAAN TERBARU YANG SELESAI (responsif tanpa scroll samping)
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
                    'Pekerjaan terbaru yang selesai',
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
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'Belum ada pekerjaan yang selesai.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < completedBookings.length; i++) ...[
                        _completedRow(context, completedBookings[i]),
                        if (i < completedBookings.length - 1)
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

  Widget _statBox(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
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
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondaryOf(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _periodCard(
    BuildContext context, {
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

  Widget _completedRow(BuildContext context, Booking booking) {
    final invStatus = (booking.invoice?['status']?.toString() ?? 'paid');
    final amount = _amountFor(booking);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingDetailScreen(booking: booking),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '#${booking.id}  ',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
                Expanded(
                  child: Text(
                    booking.service?.name ?? 'Layanan Servis',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimaryOf(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatRupiah(amount),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatDate(booking.scheduledDate),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                ),
                AppStatusBadge(status: invStatus, isInvoice: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
