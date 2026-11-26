import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_status_badge.dart';

class BookingDetailScreen extends StatefulWidget {
  final Booking booking;

  const BookingDetailScreen({super.key, required this.booking});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking _booking;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  /// Dialog konfirmasi pembatalan dengan kolom alasan
  Future<void> _showCancelDialog() async {
    final reasonController = TextEditingController();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan Pesanan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Apakah Anda yakin ingin membatalkan pesanan ini?\nPelanggan akan menerima notifikasi pembatalan.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alasan pembatalan (opsional)',
                border: OutlineInputBorder(),
                hintText: 'Contoh: Ada halangan mendadak...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isUpdating = true);

    try {
      await ApiService.updateBookingStatus(
        _booking.id,
        'cancelled',
        notes: reasonController.text.trim().isEmpty
            ? null
            : reasonController.text.trim(),
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan berhasil dibatalkan. Pelanggan telah diberitahu.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showStatusConfirmDialog({
    required String title,
    required String content,
    required String targetStatus,
    required String successMessage,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Lanjutkan'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isUpdating = true);

    try {
      await ApiService.updateBookingStatus(_booking.id, targetStatus);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = _booking.customer ?? {};
    final service = _booking.service;

    final statusLower = _booking.status.toLowerCase().trim();
    final isPending = statusLower == 'pending' || statusLower == 'menunggu';
    final isConfirmed = statusLower == 'confirmed' || statusLower == 'dikonfirmasi';
    final isInProgress = statusLower == 'in_progress' || statusLower == 'sedang dikerjakan';
    final isCompleted = statusLower == 'completed' || statusLower == 'selesai';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Detail Tugas #${_booking.id}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. INFORMASI TUGAS
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Informasi Tugas',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(child: _detailItem('ID Tugas', '#${_booking.id}')),
                      Expanded(child: _detailItem('Tanggal Jadwal', _booking.scheduledDate != null ? formatDate(_booking.scheduledDate!) : '-')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _detailItem('Layanan', service?.name ?? '-')),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Status', style: TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 4),
                            AppStatusBadge(status: _booking.status),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _detailItem('Harga', formatRupiah(service?.price ?? 0)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. DATA PELANGGAN
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.person_outline, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Data Pelanggan',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(child: _detailItem('Nama', customer['name']?.toString() ?? '-')),
                      Expanded(child: _detailItem('Telepon', customer['phone']?.toString() ?? '-')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _detailItem('Email', customer['email']?.toString() ?? '-')),
                      Expanded(child: _detailItem('Alamat', _booking.serviceLocation.isNotEmpty ? _booking.serviceLocation : (customer['address']?.toString() ?? '-'))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. TIMELINE
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Timeline',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  _timelineItem(
                    title: 'Dibuat',
                    isDone: true,
                    dotColor: Colors.green,
                  ),
                  _timelineItem(
                    title: 'Dikonfirmasi',
                    isDone: isConfirmed || isInProgress || isCompleted,
                    dotColor: Colors.lightBlue,
                  ),
                  _timelineItem(
                    title: 'Sedang Dikerjakan',
                    isDone: isInProgress || isCompleted,
                    dotColor: Colors.amber,
                  ),
                  _timelineItem(
                    title: 'Selesai',
                    isDone: isCompleted,
                    dotColor: Colors.green,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. INFORMASI CEPAT
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.flash_on_outlined, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Text(
                        'Informasi Cepat',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(child: _detailItem('Estimasi Durasi', '2 Jam')),
                      Expanded(child: _detailItem('Prioritas', 'Normal')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 5. TOMBOL AKSI
          if (_isUpdating)
            const Center(child: CircularProgressIndicator())
          else
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, size: 16),
                        label: const Text('Kembali'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    if (isPending) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showStatusConfirmDialog(
                            title: 'Konfirmasi Tugas',
                            content: 'Apakah Anda ingin menerima tugas ini?',
                            targetStatus: 'confirmed',
                            successMessage: 'Tugas berhasil dikonfirmasi!',
                          ),
                          icon: const Icon(Icons.check_circle_outline, size: 16),
                          label: const Text('Terima Tugas'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                    if (isConfirmed) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showStatusConfirmDialog(
                            title: 'Mulai Pengerjaan',
                            content: 'Apakah Anda ingin mulai mengerjakan tugas ini?',
                            targetStatus: 'in_progress',
                            successMessage: 'Status: Sedang dikerjakan.',
                          ),
                          icon: const Icon(Icons.play_arrow, size: 16),
                          label: const Text('Mulai'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.orange,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                    if (isInProgress) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showStatusConfirmDialog(
                            title: 'Selesaikan Tugas',
                            content: 'Apakah pengerjaan servis ini sudah selesai?',
                            targetStatus: 'completed',
                            successMessage: 'Tugas berhasil diselesaikan!',
                          ),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Selesai'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.success,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                // Tombol Batalkan — tampil hanya jika status pending atau confirmed
                if (isPending || isConfirmed) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showCancelDialog(),
                      icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.red),
                      label: const Text(
                        'Batalkan Pesanan',
                        style: TextStyle(color: Colors.red),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _detailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _timelineItem({
    required String title,
    required bool isDone,
    required Color dotColor,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone ? dotColor : Colors.grey.shade300,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 28,
                color: isDone ? dotColor.withOpacity(0.4) : Colors.grey.shade200,
              ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                color: isDone ? AppColors.textPrimary : Colors.grey.shade400,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String formatRupiah(num price) {
    return 'Rp ${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}';
  }
}
