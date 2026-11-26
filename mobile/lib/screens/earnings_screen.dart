import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import 'booking_detail_screen.dart';

class EarningsScreen extends StatelessWidget {
  final List<Booking> bookings;

  const EarningsScreen({super.key, required this.bookings});

  @override
  Widget build(BuildContext context) {
    // 1. Filter pekerjaan yang berstatus selesai
    final completedBookings = bookings.where((b) => b.isCompleted).toList();

    // 2. Hitung Total Penghasilan
    double totalEarnings = 0;
    for (var b in completedBookings) {
      totalEarnings += (b.service?.price ?? 0);
    }

    // 3. Hitung Penghasilan Bulan Ini
    final now = DateTime.now();
    double monthlyEarnings = 0;
    for (var b in completedBookings) {
      if (b.scheduledDate != null &&
          b.scheduledDate!.year == now.year &&
          b.scheduledDate!.month == now.month) {
        monthlyEarnings += (b.service?.price ?? 0);
      }
    }

    // 4. Hitung Rata-rata Per Job
    double averagePerJob = completedBookings.isNotEmpty
        ? totalEarnings / completedBookings.length
        : 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Penghasilan Saya'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Ringkasan Statistik Penghasilan (Grid 2x2)
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  title: 'Total Penghasilan',
                  value: _formatRupiah(totalEarnings),
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: Colors.green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryCard(
                  title: 'Bulan Ini',
                  value: _formatRupiah(monthlyEarnings),
                  icon: Icons.calendar_month_outlined,
                  iconColor: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  title: 'Rata-rata Per Job',
                  value: _formatRupiah(averagePerJob),
                  icon: Icons.bar_chart_outlined,
                  iconColor: Colors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summaryCard(
                  title: 'Menunggu Bayar',
                  value: 'Rp 0',
                  icon: Icons.hourglass_empty_outlined,
                  iconColor: Colors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Header Judul Daftar Pekerjaan Selesai
          const Row(
            children: [
              Icon(Icons.list_alt_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Pekerjaan Terbaru yang Selesai',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Daftar Riwayat Pekerjaan Selesai
          if (completedBookings.isEmpty)
            const AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Belum Ada Transaksi',
              description:
              'Pekerjaan yang telah selesai akan dihitung sebagai penghasilan di sini.',
            )
          else
            ...completedBookings
                .map((booking) => _earningItemCard(context, booking)),
        ],
      ),
    );
  }

  Widget _summaryCard({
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 22, color: iconColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _earningItemCard(BuildContext context, Booking booking) {
    final customerName = booking.customer?['name']?.toString() ?? '-';
    final price = booking.service?.price ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.service?.name ?? 'Layanan Servis',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pelanggan: $customerName • ${booking.scheduledDate != null ? formatDate(booking.scheduledDate!) : '-'}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatRupiah(price),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: const Text(
                    'Paid',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BookingDetailScreen(booking: booking),
                      ),
                    );
                  },
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 18),
                  tooltip: 'Detail',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatRupiah(num price) {
    return 'Rp ${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }
}
