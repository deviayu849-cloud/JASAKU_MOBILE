import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/invoice.dart';
import '../models/payment.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_status_badge.dart';

/// Halaman Detail Invoice pelanggan — persis tampilan Web JASAKU.
class InvoiceDetailScreen extends StatefulWidget {
  final Invoice invoice;
  final User customer;
  final Booking? booking;
  final VoidCallback? onPay;
  final VoidCallback? onBackToDashboard;

  const InvoiceDetailScreen({
    super.key,
    required this.invoice,
    required this.customer,
    this.booking,
    this.onPay,
    this.onBackToDashboard,
  });

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _loadingPayments = true;
  List<Payment> _payments = [];

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    try {
      final list = await ApiService.getInvoicePayments(widget.invoice.id);
      if (!mounted) return;
      setState(() {
        _payments = list;
        _loadingPayments = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPayments = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final booking = widget.booking;
    final bookingMap = invoice.booking;
    final serviceMap = bookingMap?['service'] as Map?;
    final techMap = bookingMap?['technician'] as Map?;

    final serviceName = booking?.service?.name ??
        serviceMap?['name']?.toString() ??
        'Layanan Servis';
    final servicePrice = booking?.service?.price ??
        double.tryParse('${serviceMap?['price'] ?? ''}') ??
        invoice.subtotal;
    final scheduledDate = booking?.scheduledDate ??
        (bookingMap?['scheduled_date'] != null
            ? DateTime.tryParse(bookingMap!['scheduled_date'].toString())
            : null);
    final technicianName = booking?.technician?.name ??
        techMap?['name']?.toString() ??
        '-';
    final bookingStatus = booking?.status ??
        bookingMap?['status']?.toString() ??
        'pending';

    final approvedPayment = _payments
        .where((p) => p.status.toLowerCase() == 'approved')
        .toList();
    final paidDate = approvedPayment.isNotEmpty
        ? (approvedPayment.first.approvedDate ??
            approvedPayment.first.submittedDate)
        : (invoice.latestPayment?['approved_date'] != null
            ? DateTime.tryParse(
                invoice.latestPayment!['approved_date'].toString())
            : null);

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
          // 1. HEADER: Invoice INV-XXXX
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded,
                  color: AppColors.blue400, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Invoice ${invoice.invoiceNumber}',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. CARD DETAIL INVOICE (persis Web)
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
                      const Icon(Icons.receipt_outlined,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Detail Invoice',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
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
                      // Data Pelanggan
                      Text(
                        'Data Pelanggan',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.customer.name,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.customer.email,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      if (widget.customer.phone.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.customer.phone,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                      ],
                      if (widget.customer.address.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.customer.address,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Divider(height: 1, color: AppColors.borderOf(context)),
                      const SizedBox(height: 16),

                      // Data Invoice
                      Text(
                        'Data Invoice',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _kvRow(context, 'Nomor:', invoice.invoiceNumber),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            'Status:  ',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryOf(context),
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
                      _kvRow(
                        context,
                        'Tanggal:',
                        invoice.createdAt != null
                            ? formatDate(invoice.createdAt!)
                            : '-',
                      ),
                      const SizedBox(height: 6),
                      _kvRow(
                        context,
                        'Jatuh Tempo:',
                        invoice.dueDate != null
                            ? formatDate(invoice.dueDate!)
                            : '-',
                      ),
                      if (paidDate != null) ...[
                        const SizedBox(height: 6),
                        _kvRow(
                          context,
                          'Tanggal Pembayaran:',
                          formatDate(paidDate),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Divider(height: 1, color: AppColors.borderOf(context)),
                      const SizedBox(height: 16),

                      // Detail Layanan
                      Text(
                        'Detail Layanan',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: AppColors.borderOf(context)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    serviceName,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                ),
                                Text(
                                  formatRupiah(servicePrice),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                            if (scheduledDate != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Jadwal: ${formatDate(scheduledDate)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Subtotal, Pajak, Total
                      _summaryRow(
                          context, 'Subtotal:', formatRupiah(invoice.subtotal)),
                      Divider(height: 16, color: AppColors.borderOf(context)),
                      _summaryRow(
                          context, 'Pajak (10%):', formatRupiah(invoice.tax)),
                      Divider(height: 16, color: AppColors.borderOf(context)),
                      _summaryRow(
                        context,
                        'Total:',
                        formatRupiah(invoice.total),
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3. CARD PEMESANAN TERKAIT (persis Gambar 4)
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
                      const Icon(Icons.event_available_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Pemesanan Terkait',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ID Pemesanan:',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
                          Text(
                            '#${invoice.bookingId}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandBlue(context),
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 20, color: AppColors.borderOf(context)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Teknisi:',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
                          Text(
                            technicianName,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryOf(context),
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 20, color: AppColors.borderOf(context)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Status Pemesanan:',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
                          AppStatusBadge(status: bookingStatus),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4. CARD RIWAYAT PEMBAYARAN (persis Web kanan)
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
                      const Icon(Icons.history_rounded,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Riwayat Pembayaran',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                if (_loadingPayments)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (_payments.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Belum ada riwayat pembayaran.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < _payments.length; i++) ...[
                        _paymentRow(context, _payments[i]),
                        if (i < _payments.length - 1)
                          Divider(
                              height: 1, color: AppColors.borderOf(context)),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 5. CARD DETAIL INVOICE ANDA (tombol Bayar / Kembali ke Dashboard)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Column(
              children: [
                Text(
                  'Detail Invoice Anda',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 12),
                if (!invoice.isPaid &&
                    !invoice.hasPendingPayment &&
                    widget.onPay != null) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onPay!.call();
                      },
                      icon: const Icon(Icons.payment_rounded, size: 17),
                      label: const Text(
                        'Bayar Invoice',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 42),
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
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onBackToDashboard?.call();
                    },
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: const Text(
                      'Kembali ke Dashboard',
                      style: TextStyle(fontWeight: FontWeight.w600),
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
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _kvRow(BuildContext context, String label, String value) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 13,
          color: AppColors.textSecondaryOf(context),
        ),
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, String value,
      {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15 : 13.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: bold
                ? AppColors.textPrimaryOf(context)
                : AppColors.textSecondaryOf(context),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
      ],
    );
  }

  Widget _paymentRow(BuildContext context, Payment p) {
    final s = p.status.toLowerCase();
    final (statusLabel, statusColor) = switch (s) {
      'approved' => ('Approved', AppColors.success),
      'rejected' => ('Rejected', AppColors.danger),
      _ => ('Pending', AppColors.warning),
    };
    final date = p.submittedDate ?? p.approvedDate;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paymentMethodLabel(p.paymentMethod),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date != null ? formatDate(date) : '-',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupiah(p.amount),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
