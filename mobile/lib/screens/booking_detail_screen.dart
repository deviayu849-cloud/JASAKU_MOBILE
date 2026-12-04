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
  final _completionNotesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  @override
  void dispose() {
    _completionNotesCtrl.dispose();
    super.dispose();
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
    String? notes,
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
      await ApiService.updateBookingStatus(
        _booking.id,
        targetStatus,
        notes: (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null,
      );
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
    final customerName = customer['name']?.toString() ?? '-';
    final customerEmail = customer['email']?.toString() ?? '-';
    final customerPhone = customer['phone']?.toString() ?? '-';
    final location = _booking.serviceLocation.isNotEmpty
        ? _booking.serviceLocation
        : (customer['address']?.toString() ?? '-');

    final statusLower = _booking.status.toLowerCase().trim();
    final isPending = statusLower == 'pending' || statusLower == 'menunggu';
    final isConfirmed =
        statusLower == 'confirmed' || statusLower == 'dikonfirmasi';
    final isInProgress =
        statusLower == 'in_progress' || statusLower == 'sedang dikerjakan';
    final isCompleted = statusLower == 'completed' || statusLower == 'selesai';
    final invoice = _booking.invoice;
    final invoiceNumber = invoice?['invoice_number']?.toString() ?? '-';
    final invoiceTotal =
        double.tryParse('${invoice?['total'] ?? ''}') ?? (service?.price ?? 0);
    final invoiceStatus =
        (invoice?['status']?.toString() ?? 'issued').toLowerCase();
    final isInvoicePaid = invoiceStatus == 'paid';

    Widget infoRow(String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
          ],
        ),
      );
    }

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
          // 1. HEADER: Detail Pesanan #ID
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
                  Icons.assignment_turned_in_outlined,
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
                      'Detail Pesanan #${_booking.id}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      'Informasi pesanan dan layanan pelanggan.',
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

          // 2. CARD INFORMASI LAYANAN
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
                    Expanded(
                      child: Text(
                        'Informasi Layanan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ),
                    AppStatusBadge(status: _booking.status),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderOf(context)),
                const SizedBox(height: 8),
                infoRow('Layanan', service?.name ?? '-'),
                infoRow(
                  'Jadwal',
                  _booking.scheduledDate != null
                      ? formatDate(_booking.scheduledDate!)
                      : '-',
                ),
                infoRow('Harga', formatRupiah(service?.price ?? 0)),
                infoRow('Alamat layanan', location),
                infoRow(
                  'Catatan pelanggan',
                  _booking.notes.isNotEmpty ? _booking.notes : '-',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. CARD PELANGGAN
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
                Text(
                  'Pelanggan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderOf(context)),
                const SizedBox(height: 12),
                Text(
                  customerName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  customerEmail,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  customerPhone,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. CARD AKSI PENGERJAAN (persis Web untuk Completed, In Progress, Cancelled, Pending/Confirmed)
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
                    const Icon(Icons.bolt_rounded,
                        color: AppColors.blue400, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      'Aksi Pengerjaan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderOf(context)),
                const SizedBox(height: 14),
                if (_isUpdating)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else ...[
                  if (isCompleted) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 18, color: AppColors.success),
                              SizedBox(width: 8),
                              Text(
                                'Pekerjaan Selesai!',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Divider(
                            height: 1,
                            color: AppColors.success.withValues(alpha: 0.25),
                          ),
                          const SizedBox(height: 10),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.success,
                                height: 1.5,
                              ),
                              children: [
                                const TextSpan(text: 'Invoice: '),
                                TextSpan(
                                  text: invoiceNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                const TextSpan(text: '\nTotal Tagihan: '),
                                TextSpan(
                                  text: formatRupiah(invoiceTotal),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Status Bayar:',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isInvoicePaid
                                      ? AppColors.success
                                      : const Color(0xFFF59E0B))
                                  .withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: (isInvoicePaid
                                        ? AppColors.success
                                        : const Color(0xFFF59E0B))
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              isInvoicePaid
                                  ? 'Sudah Dibayar (Lunas)'
                                  : 'Menunggu Pembayaran Pelanggan',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isInvoicePaid
                                    ? AppColors.success
                                    : const Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (isInProgress) ...[
                    Text(
                      'Pekerjaan sedang berlangsung. Klik Selesai Pengerjaan jika sudah beres — invoice akan otomatis dikirim ke pelanggan untuk pembayaran.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'CATATAN PENYELESAIAN (OPSIONAL)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _completionNotesCtrl,
                      maxLines: 3,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textPrimaryOf(context),
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Contoh: Layar sudah diganti dan dites normal...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMutedOf(context),
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceOf(context),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: AppColors.borderOf(context)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: AppColors.borderOf(context)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _showStatusConfirmDialog(
                          title: 'Selesai Pengerjaan',
                          content:
                              'Apakah pengerjaan servis ini sudah selesai?',
                          targetStatus: 'completed',
                          successMessage:
                              'Pekerjaan selesai! Invoice telah dikirim ke pelanggan.',
                          notes: _completionNotesCtrl.text,
                        ),
                        icon: const Icon(Icons.check_circle_outline_rounded,
                            size: 17),
                        label: const Text(
                          'Selesai Pengerjaan',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (isPending) ...[
                    SizedBox(
                      width: double.infinity,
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
                          backgroundColor: AppColors.success,
                          minimumSize: const Size(0, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (isConfirmed) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _showStatusConfirmDialog(
                          title: 'Mulai Pengerjaan',
                          content:
                              'Apakah Anda ingin mulai mengerjakan tugas ini?',
                          targetStatus: 'in_progress',
                          successMessage: 'Status: Sedang dikerjakan.',
                        ),
                        icon: const Icon(Icons.play_arrow, size: 16),
                        label: const Text('Mulai Pengerjaan'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange,
                          minimumSize: const Size(0, 42),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (isPending || isConfirmed) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showCancelDialog(),
                        icon: const Icon(Icons.cancel_outlined,
                            size: 16, color: AppColors.danger),
                        label: const Text(
                          'Batalkan Pesanan',
                          style: TextStyle(color: AppColors.danger),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 42),
                          side: const BorderSide(color: AppColors.danger),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        foregroundColor: AppColors.textSecondaryOf(context),
                        side: BorderSide(color: AppColors.borderOf(context)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Kembali ke Pesanan'),
                    ),
                  ),
                ],
              ],
            ),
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
