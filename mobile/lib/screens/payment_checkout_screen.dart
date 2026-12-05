import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/invoice.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

/// Halaman Checkout Pembayaran — persis tampilan Web JASAKU.
class PaymentCheckoutScreen extends StatefulWidget {
  final Invoice invoice;
  final Booking? booking;

  const PaymentCheckoutScreen({
    super.key,
    required this.invoice,
    this.booking,
  });

  @override
  State<PaymentCheckoutScreen> createState() => _PaymentCheckoutScreenState();
}

class _PaymentCheckoutScreenState extends State<PaymentCheckoutScreen> {
  String _selectedMethod = 'qris';
  late final TextEditingController _amountCtrl;
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _proofPath;
  String? _proofName;
  bool _isSubmitting = false;

  double get _maxAmount => widget.invoice.remainingAmount > 0
      ? widget.invoice.remainingAmount
      : widget.invoice.total;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: _maxAmount.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickProof() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (picked != null && picked.files.single.path != null && mounted) {
      setState(() {
        _proofPath = picked.files.single.path;
        _proofName = picked.files.single.name;
      });
    }
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll('.', '').trim());
    if (amount == null || amount <= 0) {
      _showError('Masukkan jumlah pembayaran yang valid.');
      return;
    }
    if (amount > _maxAmount + 0.01) {
      _showError('Jumlah melebihi maksimal ${formatRupiah(_maxAmount)}.');
      return;
    }
    final isCash = _selectedMethod == 'cash';
    if (!isCash && (_proofPath == null || _proofPath!.isEmpty)) {
      _showError('Mohon unggah bukti foto pembayaran terlebih dahulu.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ApiService.submitPayment(
        invoiceId: widget.invoice.id,
        amount: amount,
        paymentMethod: _selectedMethod,
        referenceNumber: isCash ? null : _refCtrl.text.trim(),
        paymentProofPath: isCash ? null : _proofPath,
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isCash
                ? 'Pengajuan pembayaran tunai berhasil dikirim! Menunggu konfirmasi admin.'
                : 'Pembayaran berhasil dikirim! Menunggu verifikasi admin.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    final technicianName = booking?.technician?.name ??
        techMap?['name']?.toString() ??
        '-';
    final scheduledDate = booking?.scheduledDate ??
        (bookingMap?['scheduled_date'] != null
            ? DateTime.tryParse(bookingMap!['scheduled_date'].toString())
            : null);

    final statusLabel = invoice.isPaid
        ? 'Lunas'
        : (invoice.hasPendingPayment ? 'Menunggu Verifikasi' : 'Belum Dibayar');
    final statusColor = invoice.isPaid
        ? AppColors.success
        : (invoice.hasPendingPayment
            ? AppColors.primary
            : const Color(0xFFF59E0B));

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
          // 1. HEADER: Checkout Pembayaran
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
                child: const Icon(Icons.credit_card_rounded,
                    color: AppColors.blue400, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Checkout Pembayaran',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      'Periksa detail tagihan dan pilih metode pembayaran yang Anda inginkan.',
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

          // 2. CARD 1: 1. Periksa Pesanan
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
                      Expanded(
                        child: Text(
                          '1. Periksa Pesanan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.4),
                          ),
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
                ),
                Divider(height: 1, color: AppColors.borderOf(context)),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderOf(context)),
                    ),
                    child: Column(
                      children: [
                        _orderInfoRow(
                            context, 'Nomor Invoice', invoice.invoiceNumber),
                        Divider(height: 1, color: AppColors.borderOf(context)),
                        _orderInfoRow(context, 'Layanan', serviceName),
                        Divider(height: 1, color: AppColors.borderOf(context)),
                        _orderInfoRow(context, 'Teknisi', technicianName),
                        Divider(height: 1, color: AppColors.borderOf(context)),
                        _orderInfoRow(
                          context,
                          'Tanggal Layanan',
                          scheduledDate != null
                              ? formatDate(scheduledDate)
                              : '-',
                        ),
                        Divider(height: 1, color: AppColors.borderOf(context)),
                        _orderInfoRow(
                          context,
                          'Batas Pembayaran',
                          invoice.dueDate != null
                              ? formatDate(invoice.dueDate!)
                              : '-',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. CARD RINGKASAN PESANAN (persis Web kanan)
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
                      const Icon(Icons.calculate_outlined,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        'Ringkasan Pesanan',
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
                      _summaryRow(
                        context,
                        'Subtotal Layanan',
                        formatRupiah(invoice.subtotal),
                      ),
                      const SizedBox(height: 10),
                      _summaryRow(
                        context,
                        'Pajak (PPN 10%)',
                        formatRupiah(invoice.tax),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Bayar',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandBlue(context),
                            ),
                          ),
                          Text(
                            formatRupiah(invoice.total),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandBlue(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Info PPN 10% (safe nested container)
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                  color: AppColors.primary, width: 3),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(Icons.info_outline_rounded,
                                    size: 16, color: AppColors.blue400),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'PPN 10% berlaku untuk semua metode pembayaran. Untuk pembayaran tunai, PPN 10% akan disetorkan oleh teknisi ke Admin JASAKU.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: AppColors.textSecondaryOf(context),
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
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. CARD 2: 2. Status & Metode Pembayaran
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
                      const Icon(Icons.account_balance_wallet_outlined,
                          size: 18, color: AppColors.blue400),
                      const SizedBox(width: 8),
                      Text(
                        '2. Status & Metode Pembayaran',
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
                      // 4 Metode Pembayaran
                      _methodTile(
                        keyValue: 'qris',
                        icon: Icons.qr_code_2_rounded,
                        color: const Color(0xFFEF4444),
                        title: 'QRIS',
                        subtitle: 'Scan QRIS & upload bukti bayar',
                      ),
                      const SizedBox(height: 10),
                      _methodTile(
                        keyValue: 'cash',
                        icon: Icons.payments_rounded,
                        color: AppColors.success,
                        title: 'Tunai ke Teknisi',
                        subtitle: 'Bayar langsung (termasuk PPN 10%)',
                      ),
                      const SizedBox(height: 10),
                      _methodTile(
                        keyValue: 'bank_transfer',
                        icon: Icons.account_balance_rounded,
                        color: AppColors.primary,
                        title: 'Transfer Bank',
                        subtitle: 'BCA, Mandiri, BNI',
                      ),
                      const SizedBox(height: 10),
                      _methodTile(
                        keyValue: 'e_wallet',
                        icon: Icons.smartphone_rounded,
                        color: const Color(0xFF8B5CF6),
                        title: 'E-Wallet',
                        subtitle: 'GoPay, OVO, DANA, LinkAja',
                      ),
                      const SizedBox(height: 16),

                      // JUMLAH PEMBAYARAN * (persis Web: di atas detail metode)
                      RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: AppColors.textSecondaryOf(context),
                          ),
                          children: const [
                            TextSpan(text: 'JUMLAH PEMBAYARAN'),
                            TextSpan(
                              text: ' *',
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _amountCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                        decoration: InputDecoration(
                          prefixText: 'Rp  ',
                          prefixStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondaryOf(context),
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceOf(context),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 13),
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
                      const SizedBox(height: 6),
                      Text(
                        'Maksimal tagihan (termasuk PPN 10%): ${formatRupiah(_maxAmount)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // DETAIL METODE PEMBAYARAN (QRIS / Transfer Bank / E-Wallet / Tunai)
                      if (_selectedMethod == 'qris')
                        _buildQrisSection(context)
                      else if (_selectedMethod == 'bank_transfer')
                        _buildBankTransferSection(context)
                      else if (_selectedMethod == 'e_wallet')
                        _buildEWalletSection(context)
                      else
                        _buildCashSection(context),
                      const SizedBox(height: 14),

                      // BOX REFERENSI & UPLOAD BUKTI FOTO (hanya untuk QRIS / Transfer Bank / E-Wallet; Tunai tidak perlu bukti foto)
                      if (_selectedMethod != 'cash') ...[
                        _buildProofUploadBox(context),
                        const SizedBox(height: 16),
                      ],

                      // Banner Perlindungan Transaksi JASAKU (safe nested container)
                      Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                  color: AppColors.success, width: 3.5),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(Icons.verified_user_outlined,
                                    size: 20, color: AppColors.success),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Perlindungan Transaksi JASAKU',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimaryOf(context),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Setiap transaksi tercatat rapi di riwayat invoice dan diverifikasi secara transparan.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color:
                                            AppColors.textSecondaryOf(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Tombol Lanjutkan Pembayaran + Kembali
                      if (!invoice.isPaid && !invoice.hasPendingPayment)
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: ElevatedButton.icon(
                                onPressed: _isSubmitting ? null : _submit,
                                icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 17),
                                label: Text(
                                  _isSubmitting
                                      ? 'Memproses...'
                                      : 'Lanjutkan Pembayaran',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 44),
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
                                onPressed: _isSubmitting
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back_rounded,
                                    size: 16),
                                label: const Text('Kembali'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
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
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded, size: 16),
                            label: const Text('Kembali'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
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
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _copyText(String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label ($text) berhasil disalin!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildBankTransferSection(BuildContext context) {
    Widget bankBox(String bankName, String displayNum, String copyNum) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bankName,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    displayNum,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppColors.brandBlue(context),
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton(
              onPressed: () => _copyText(bankName, copyNum),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                foregroundColor: AppColors.brandBlue(context),
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.45),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Salin', style: TextStyle(fontSize: 12.5)),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: AppColors.textSecondaryOf(context),
              ),
              children: [
                const TextSpan(
                  text:
                      'Transfer sesuai total tagihan ke salah satu rekening resmi ',
                ),
                TextSpan(
                  text: 'PT JASAKU',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const TextSpan(
                  text:
                      ' berikut, lalu unggah bukti foto transfer di bawah agar langsung tercatat ',
                ),
                TextSpan(
                  text: 'Lunas',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const TextSpan(text: ':'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          bankBox('Bank BCA', '123 456 7890', '1234567890'),
          const SizedBox(height: 8),
          bankBox('Bank Mandiri', '987 654 3210', '9876543210'),
          const SizedBox(height: 8),
          bankBox('Bank BNI', '246 813 5790', '2468135790'),
        ],
      ),
    );
  }

  Widget _buildEWalletSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: AppColors.textSecondaryOf(context),
              ),
              children: [
                const TextSpan(text: 'Transfer via '),
                TextSpan(
                  text: 'DANA / OVO / GoPay',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const TextSpan(
                  text:
                      ' ke nomor Admin JASAKU berikut, lalu unggah bukti foto pembayaran di bawah agar langsung tercatat ',
                ),
                TextSpan(
                  text: 'Lunas',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const TextSpan(text: ':'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DANA Admin JASAKU',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '0895325943083',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.brandBlue(context),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () =>
                      _copyText('DANA Admin JASAKU', '0895325943083'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    foregroundColor: AppColors.brandBlue(context),
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Salin', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: RichText(
        text: TextSpan(
          style: TextStyle(
            fontSize: 12.5,
            height: 1.45,
            color: AppColors.textSecondaryOf(context),
          ),
          children: [
            TextSpan(
              text: 'Bayar Tunai ke Teknisi (Termasuk PPN 10%):\n',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            const TextSpan(text: 'Serahkan uang tunai sebesar '),
            TextSpan(
              text: formatRupiah(_maxAmount),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            const TextSpan(
              text:
                  ' langsung kepada teknisi. Tidak perlu mengunggah bukti foto — pembayaran akan tercatat menunggu konfirmasi dari admin, dan PPN 10% akan disetorkan oleh teknisi ke Admin JASAKU.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProofUploadBox(BuildContext context) {
    final proofLabel = switch (_selectedMethod) {
      'bank_transfer' => 'UPLOAD BUKTI FOTO TRANSFER BANK',
      'qris' => 'UPLOAD BUKTI FOTO PEMBAYARAN QRIS',
      'e_wallet' => 'UPLOAD BUKTI FOTO PEMBAYARAN E-WALLET',
      _ => 'UPLOAD BUKTI FOTO PEMBAYARAN TUNAI',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedMethod != 'cash') ...[
            Text(
              'NOMOR REFERENSI TRANSFER (OPSIONAL)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _refCtrl,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimaryOf(context),
              ),
              decoration: InputDecoration(
                hintText: 'Contoh: Nomor referensi transfer atau RRN QRIS',
                hintStyle: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMutedOf(context),
                ),
                filled: true,
                fillColor: AppColors.cardOf(context),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.borderOf(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.borderOf(context)),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Label Upload Bukti *
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: AppColors.textSecondaryOf(context),
              ),
              children: [
                TextSpan(text: proofLabel),
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.danger),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _isSubmitting ? null : _pickProof,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.borderOf(context).withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Choose File',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _proofName ?? 'No file chosen',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: _proofName != null
                            ? AppColors.textPrimaryOf(context)
                            : AppColors.textMutedOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Format JPG, PNG, atau PDF. Unggah screenshot transaksi berhasil Anda.',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textMutedOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrisSection(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.textSecondaryOf(context),
              ),
              children: [
                const TextSpan(
                  text:
                      'Scan kode QRIS di bawah dengan e-wallet atau mobile banking Anda, masukkan nominal ',
                ),
                TextSpan(
                  text: formatRupiah(_maxAmount),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandBlue(context),
                  ),
                ),
                const TextSpan(
                  text:
                      ', lalu unggah bukti foto pembayaran di bawah agar langsung tercatat ',
                ),
                TextSpan(
                  text: 'Lunas',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Kartu QRIS Putih (otomatis tampilkan qris.png jika ada, fallback ke kartu QRIS JASAKU OFFICIAL persis Web)
          Image.network(
            AppConfig.qrisImageUrl,
            width: 260,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _jasakuOfficialQrisCard(),
          ),
          const SizedBox(height: 16),

          // Tombol Unduh Gambar QRIS
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Kode QRIS siap digunakan. Anda dapat melakukan screenshot atau langsung scan QRIS JASAKU OFFICIAL di atas.',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.download_rounded, size: 17),
            label: const Text(
              'Unduh Gambar QRIS',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.brandBlue(context),
              side: BorderSide(
                color: AppColors.primary.withValues(alpha: 0.45),
              ),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jasakuOfficialQrisCard() {
    return Container(
      width: 260,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Merah QRIS + GPN
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: Color(0xFFB91C1C),
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QRIS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        'QR Code Standar Pembayaran Nasional',
                        style: TextStyle(
                          fontSize: 7.5,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'GPN',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Body Putih JASAKU OFFICIAL + QR Matrix
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
            ),
            child: Column(
              children: [
                const Text(
                  'JASAKU OFFICIAL',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A),
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'NMID: ID1026000012345 • A01',
                  style: TextStyle(
                    fontSize: 9,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 12),

                // Kotak QR + Logo JK di tengah
                Container(
                  width: 158,
                  height: 158,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(136, 136),
                        painter: _StaticQrisPainter(),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'JK',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Menerima Pembayaran Semua E-Wallet & M-Banking',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'GoPay • OVO • DANA • ShopeePay • LinkAja • BCA • Mandiri • BRI • BNI',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 7.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
      ],
    );
  }

  Widget _methodTile({
    required String keyValue,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    final selected = _selectedMethod == keyValue;
    return InkWell(
      onTap: () => setState(() => _selectedMethod = keyValue),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.10)
              : AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.brandBlue(context)
                : AppColors.borderOf(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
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
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_off_rounded,
              color: selected
                  ? AppColors.brandBlue(context)
                  : AppColors.textMutedOf(context),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _StaticQrisPainter extends CustomPainter {
  static const _matrix = [
    '111111101010101111111',
    '100000100101001000001',
    '101110101110101011101',
    '101110100011001011101',
    '101110101001101011101',
    '100000100110001000001',
    '111111101010101111111',
    '000000001101000000000',
    '101101110010110110101',
    '010010011001001001010',
    '110101100000011010111',
    '001010010000000101001',
    '101101100000010110110',
    '000000001011001001001',
    '111111100100101101110',
    '100000101011000010001',
    '101110101100110111011',
    '101110100110101001100',
    '101110101001011101011',
    '100000100110100100101',
    '111111101011011011010',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF0F172A);
    final cell = size.width / _matrix.length;
    for (var r = 0; r < _matrix.length; r++) {
      final row = _matrix[r];
      for (var c = 0; c < row.length; c++) {
        if (row[c] == '1') {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
