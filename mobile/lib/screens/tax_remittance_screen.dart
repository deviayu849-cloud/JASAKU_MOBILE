import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';

class TaxRemittanceScreen extends StatefulWidget {
  final bool isAdmin;

  const TaxRemittanceScreen({super.key, this.isAdmin = false});

  @override
  State<TaxRemittanceScreen> createState() => _TaxRemittanceScreenState();
}

class _TaxRemittanceScreenState extends State<TaxRemittanceScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _remittances = [];
  Map<String, dynamic> _stats = {};
  String _adminChannel = 'DANA';
  String _adminAccount = '0895325943083';
  String _adminAccountName = 'Admin JASAKU';
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = widget.isAdmin
          ? await ApiService.getAdminTaxRemittances(
              status: _statusFilter.isEmpty ? null : _statusFilter,
            )
          : await ApiService.getTechnicianTaxRemittances();

      if (!mounted) return;
      final rawList = (data['remittances'] as List?) ?? [];
      setState(() {
        _remittances = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _stats = (data['stats'] is Map)
            ? Map<String, dynamic>.from(data['stats'] as Map)
            : {};
        _adminChannel = data['admin_channel']?.toString() ?? 'DANA';
        _adminAccount = data['admin_account']?.toString() ?? '0895325943083';
        _adminAccountName =
            data['admin_account_name']?.toString() ?? 'Admin JASAKU';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _copyAdminAccount() async {
    await Clipboard.setData(ClipboardData(text: _adminAccount));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Nomor $_adminChannel ($_adminAccount) berhasil disalin!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _openSubmitDialog(Map<String, dynamic> item) async {
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String? selectedFilePath;
    String? selectedFileName;
    bool isSubmitting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.cardOf(ctx),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Kirim Bukti Setoran PPN',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(ctx),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.info.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transfer ke $_adminChannel Admin: $_adminAccount',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(ctx),
                        ),
                      ),
                      if (_adminAccountName.isNotEmpty)
                        Text(
                          'a.n. $_adminAccountName',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondaryOf(ctx),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        'Nominal PPN: ${formatRupiah(double.tryParse('${item['tax_amount'] ?? 0}') ?? 0)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: refCtrl,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimaryOf(ctx),
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Referensi Transfer (Opsional)',
                    hintText: 'Contoh: TRX-123456',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimaryOf(ctx),
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Keterangan tambahan...',
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final picked = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                          );
                          if (picked != null &&
                              picked.files.single.path != null) {
                            setDialogState(() {
                              selectedFilePath = picked.files.single.path;
                              selectedFileName = picked.files.single.name;
                            });
                          }
                        },
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(
                    selectedFileName ?? 'Pilih Bukti Transfer (JPG/PNG/PDF)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSubmitting ? null : () => Navigator.of(dialogCtx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSubmitting || selectedFilePath == null
                  ? null
                  : () async {
                      setDialogState(() => isSubmitting = true);
                      try {
                        await ApiService.submitTechnicianTaxRemittance(
                          id: item['id'] as int,
                          filePath: selectedFilePath!,
                          transferReference: refCtrl.text,
                          notes: notesCtrl.text,
                        );
                        if (!dialogCtx.mounted) return;
                        Navigator.of(dialogCtx).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Bukti transfer PPN berhasil dikirim!'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                        _load();
                      } catch (e) {
                        setDialogState(() => isSubmitting = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                e.toString().replaceFirst('Exception: ', '')),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(isSubmitting ? 'Mengirim...' : 'Kirim Bukti'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verifyAdmin(int id) async {
    try {
      await ApiService.verifyAdminTaxRemittance(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setoran PPN berhasil diverifikasi!'),
          backgroundColor: AppColors.success,
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _rejectAdmin(int id) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardOf(ctx),
        title: Text(
          'Tolak Setoran PPN',
          style: TextStyle(color: AppColors.textPrimaryOf(ctx)),
        ),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          style: TextStyle(color: AppColors.textPrimaryOf(ctx)),
          decoration: const InputDecoration(
            labelText: 'Alasan Penolakan *',
            hintText: 'Contoh: Bukti transfer buram / nominal tidak sesuai',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(reasonCtrl.text.trim());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (reason == null) return;
    try {
      await ApiService.rejectAdminTaxRemittance(id, reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setoran PPN ditolak.'),
          backgroundColor: AppColors.warning,
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final unpaidTotal = double.tryParse('${_stats['unpaid_total'] ?? 0}') ?? 0;
    final unpaidCount = int.tryParse('${_stats['unpaid_count'] ?? 0}') ?? 0;
    final pendingTotal =
        double.tryParse('${_stats['pending_total'] ?? 0}') ?? 0;
    final pendingCount = int.tryParse('${_stats['pending_count'] ?? 0}') ?? 0;
    final verifiedTotal =
        double.tryParse('${_stats['verified_total'] ?? 0}') ?? 0;
    final verifiedCount =
        int.tryParse('${_stats['verified_count'] ?? 0}') ?? 0;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 1. HEADER (persis Web: Setoran PPN Transaksi Tunai)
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
                  child: const Icon(Icons.send_rounded,
                      color: AppColors.blue400, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isAdmin
                            ? 'Verifikasi Setoran PPN'
                            : 'Setoran PPN Transaksi Tunai',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.isAdmin
                            ? 'Kelola setoran PPN 10% dari pembayaran tunai teknisi.'
                            : 'Setorkan PPN 10% dari pembayaran tunai pelanggan ke $_adminChannel Admin JASAKU.',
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

            // 2. CARD TUJUAN TRANSFER PPN (E-WALLET DANA) + SALIN NOMOR DANA
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.primary, width: 3.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tujuan Transfer PPN (E-Wallet $_adminChannel)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                children: [
                                  Text(
                                    _adminAccount,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimaryOf(context),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _adminChannel,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brandBlue(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Atas Nama: $_adminAccountName',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _copyAdminAccount,
                        icon: const Icon(Icons.copy_rounded, size: 15),
                        label: Text('Salin Nomor $_adminChannel'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          foregroundColor: AppColors.brandBlue(context),
                          side: BorderSide(
                            color: AppColors.primary.withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 3. 3 KARTU RINGKASAN (persis Web: BELUM DISETOR, MENUNGGU VERIFIKASI, SUDAH TERVERIFIKASI)
            _statCardFull(
              label: 'BELUM DISETOR',
              value: formatRupiah(unpaidTotal),
              subtitle: '$unpaidCount transaksi menunggu transfer',
              color: const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _statCardFull(
                    label: 'MENUNGGU VERIFIKASI',
                    value: formatRupiah(pendingTotal),
                    subtitle: '$pendingCount bukti transfer dicek admin',
                    color: const Color(0xFF06B6D4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCardFull(
                    label: 'SUDAH TERVERIFIKASI',
                    value: formatRupiah(verifiedTotal),
                    subtitle: '$verifiedCount setoran selesai',
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Filter Status (Admin)
            if (widget.isAdmin) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterPill('', 'Semua'),
                    const SizedBox(width: 8),
                    _filterPill('pending_verification', 'Menunggu'),
                    const SizedBox(width: 8),
                    _filterPill('unpaid', 'Belum Disetor'),
                    const SizedBox(width: 8),
                    _filterPill('verified', 'Terverifikasi'),
                    const SizedBox(width: 8),
                    _filterPill('rejected', 'Ditolak'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // 4. CARD DAFTAR KEWAJIBAN SETORAN PPN (persis Web)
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
                        const Icon(Icons.format_list_bulleted_rounded,
                            size: 18, color: AppColors.blue400),
                        const SizedBox(width: 8),
                        Text(
                          'Daftar Kewajiban Setoran PPN',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: AppColors.borderOf(context)),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: AppEmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Gagal Memuat Data',
                        description: _error!,
                        actionLabel: 'Coba Lagi',
                        onAction: _load,
                      ),
                    )
                  else if (_remittances.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 44),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 40,
                              color: AppColors.success,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada kewajiban setoran PPN dari transaksi tunai.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondaryOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (var i = 0; i < _remittances.length; i++) ...[
                          _remittanceRow(_remittances[i]),
                          if (i < _remittances.length - 1)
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
      ),
    );
  }

  Widget _statCardFull({
    required String label,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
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
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.textMutedOf(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textMutedOf(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _filterPill(String key, String label) {
    final active = _statusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) {
        setState(() => _statusFilter = key);
        _load();
      },
    );
  }

  Widget _remittanceRow(Map<String, dynamic> item) {
    final status = item['status']?.toString() ?? 'unpaid';
    final taxAmount = double.tryParse('${item['tax_amount'] ?? 0}') ?? 0;
    final cashReceived = double.tryParse('${item['cash_received'] ?? 0}') ?? 0;
    final invoice = item['invoice'] as Map?;
    final booking = item['booking'] as Map?;
    final service = booking?['service'] as Map?;
    final customer = booking?['customer'] as Map?;
    final technician = item['technician'] as Map?;
    final rejectionReason = item['rejection_reason']?.toString() ?? '';

    final (statusLabel, statusColor) = switch (status) {
      'verified' => ('Terverifikasi', AppColors.success),
      'pending_verification' => ('Menunggu Verifikasi', AppColors.warning),
      'rejected' => ('Ditolak', AppColors.danger),
      _ => ('Belum Disetor', AppColors.danger),
    };

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  invoice?['invoice_number']?.toString() ??
                      'Setoran #${item['id']}',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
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
          const SizedBox(height: 6),
          Text(
            '${service?['name'] ?? '-'}  •  Pelanggan: ${customer?['name'] ?? '-'}',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
          if (widget.isAdmin && technician != null) ...[
            const SizedBox(height: 2),
            Text(
              'Teknisi: ${technician['name'] ?? '-'}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.brandBlue(context),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tunai: ${formatRupiah(cashReceived)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
              Text(
                'PPN: ${formatRupiah(taxAmount)}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          if (status == 'rejected' && rejectionReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Alasan ditolak: $rejectionReason',
              style: const TextStyle(fontSize: 12, color: AppColors.danger),
            ),
          ],
          if (!widget.isAdmin &&
              (status == 'unpaid' || status == 'rejected')) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openSubmitDialog(item),
                icon: const Icon(Icons.upload_rounded, size: 16),
                label: const Text('Kirim Bukti Transfer PPN'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
          if (widget.isAdmin && status == 'pending_verification') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _verifyAdmin(item['id'] as int),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Verifikasi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _rejectAdmin(item['id'] as int),
                    icon: const Icon(Icons.close_rounded,
                        size: 16, color: AppColors.danger),
                    label: const Text('Tolak',
                        style: TextStyle(color: AppColors.danger)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
