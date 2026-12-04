import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/service_item.dart';
import '../models/technician.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import '../widgets/app_section_header.dart';

class OrderPage extends StatefulWidget {
  final VoidCallback? onCreated;
  final int? initialServiceId;
  final Future<List<ServiceItem>> Function()? servicesLoader;
  final Future<List<Technician>> Function()? techniciansLoader;

  const OrderPage({
    super.key,
    this.onCreated,
    this.initialServiceId,
    this.servicesLoader,
    this.techniciansLoader,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _notesController = TextEditingController();
  final _locationController = TextEditingController();
  bool _isLoading = true;
  bool _isSubmitting = false;
  List<ServiceItem> _services = [];
  List<Technician> _technicians = [];
  String _selectedCategory = 'AC';
  ServiceItem? _selectedService;
  Technician? _selectedTechnician;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  List<ServiceItem> get _filteredServices {
    if (_selectedCategory == 'Semua') return _services;
    return _services.where((s) {
      final cat = s.category.trim().isEmpty ? 'AC' : s.category.trim();
      return cat.toLowerCase() == _selectedCategory.toLowerCase();
    }).toList();
  }

  List<Technician> get _filteredTechnicians {
    final serviceCat = _selectedService?.category.trim() ?? '';
    if (serviceCat.isEmpty) return _technicians;
    final matched = _technicians.where((t) {
      return t.specialization.toLowerCase().contains(serviceCat.toLowerCase());
    }).toList();
    return matched.isNotEmpty ? matched : _technicians;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }


  @override
  void dispose() {
    _notesController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!_isLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final servicesFuture = widget.servicesLoader != null
          ? widget.servicesLoader!()
          : ApiService.getServices();
      final techniciansFuture = widget.techniciansLoader != null
          ? widget.techniciansLoader!()
          : ApiService.getTechnicians();

      final results = await Future.wait([
        servicesFuture,
        techniciansFuture,
      ]);
      if (!mounted) return;
      setState(() {
        _services = results[0] as List<ServiceItem>;
        _technicians = results[1] as List<Technician>;
        if (widget.initialServiceId != null && _services.isNotEmpty) {
          final found = _services.firstWhere(
            (s) => s.id == widget.initialServiceId,
            orElse: () => _services.first,
          );
          _selectedService = found;
          _selectedCategory =
              found.category.trim().toLowerCase() == 'gadget' ? 'Gadget' : 'AC';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e.toString());
    }
  }


  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        // Jika tanggal adalah hari ini dan jam yang pernah dipilih kurang dari 30 menit ke depan, reset jam
        if (_selectedTime != null && _isToday(picked)) {
          final chosen = DateTime(picked.year, picked.month, picked.day, _selectedTime!.hour, _selectedTime!.minute);
          final minTime = DateTime.now().add(const Duration(minutes: 30));
          if (chosen.isBefore(minTime)) {
            _selectedTime = null;
          }
        }
      });
    }
  }

  Future<void> _selectTime() async {
    final now = DateTime.now();
    final minTime = now.add(const Duration(minutes: 30));
    // Default time saran minimal 30 menit ke depan jika hari ini
    final defaultHour = _selectedDate != null && _isToday(_selectedDate!)
        ? (minTime.hour).clamp(8, 20)
        : 9;
    final defaultMinute = _selectedDate != null && _isToday(_selectedDate!)
        ? minTime.minute
        : 0;

    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay(hour: defaultHour, minute: defaultMinute),
    );

    if (picked != null) {
      if (_selectedDate != null && _isToday(_selectedDate!)) {
        final chosen = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          picked.hour,
          picked.minute,
        );
        if (chosen.isBefore(minTime)) {
          _showError('Untuk jadwal hari ini, silakan pilih waktu minimal 30 menit dari sekarang.');
          return;
        }
      }
      setState(() => _selectedTime = picked);
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  Future<void> _submit() async {
    if (_selectedService == null) {
      _showError('Silakan pilih jenis layanan servis.');
      return;
    }

    if (_selectedDate == null || _selectedTime == null) {
      _showError('Silakan tentukan tanggal dan waktu servis.');
      return;
    }

    if (_locationController.text.trim().isEmpty) {
      _showError('Alamat lokasi layanan wajib diisi.');
      return;
    }

    final scheduledDate = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    final minAllowed = DateTime.now().add(const Duration(minutes: 30));
    if (scheduledDate.isBefore(minAllowed)) {
      _showError('Jadwal servis minimal 30 menit dari waktu pemesanan saat ini.');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ApiService.createBooking(
        serviceId: _selectedService!.id,
        technicianId: _selectedTechnician?.id,
        scheduledDate: scheduledDate,
        serviceLocation: _locationController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _selectedDate = null;
        _selectedTime = null;
        _locationController.clear();
        _notesController.clear();
      });
      widget.onCreated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Booking servis berhasil dibuat!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(AppColors.primary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // 1. HEADER BUAT PEMESANAN BARU (persis Web)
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
                  Icons.add_circle_outline_rounded,
                  color: AppColors.blue400,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Buat Pemesanan Baru',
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

          // 2. KARTU FORM PEMESANAN LAYANAN (persis Web)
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Text(
                    'Form Pemesanan Layanan',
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
                      // PILIH KATEGORI JASA *
                      _webFieldLabel('PILIH KATEGORI JASA', required: true),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue:
                            _selectedCategory == 'Gadget' ? 'Gadget' : 'AC',
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'AC', child: Text('Jasa AC')),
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

                      // PILIH LAYANAN *
                      _webFieldLabel('PILIH LAYANAN', required: true),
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
                                '${s.name} (${formatRupiah(s.price)})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) =>
                            setState(() => _selectedService = val),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Daftar layanan menyesuaikan kategori jasa yang dipilih.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // PILIH TEKNISI (OPSIONAL)
                      _webFieldLabel('PILIH TEKNISI (OPSIONAL)'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<Technician?>(
                        initialValue: _filteredTechnicians
                                .any((t) => t.id == _selectedTechnician?.id)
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

                      // TANGGAL & WAKTU JADWAL *
                      _webFieldLabel('TANGGAL & WAKTU JADWAL', required: true),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          await _selectDate();
                          if (mounted && _selectedDate != null) {
                            await _selectTime();
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.cardOf(context),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderOf(context)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (_selectedDate != null && _selectedTime != null)
                                      ? '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year} ${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
                                      : 'dd/mm/yyyy --:--',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: (_selectedDate != null &&
                                            _selectedTime != null)
                                        ? AppColors.textPrimaryOf(context)
                                        : AppColors.textMutedOf(context),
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
                        'Pilih tanggal dan waktu kapan Anda ingin layanan dilakukan (min. 30 menit dari sekarang)',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMutedOf(context),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // LOKASI SERVIS *
                      _webFieldLabel('LOKASI SERVIS', required: true),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _locationController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          hintText:
                              'Contoh: Jl. Mawar No. 12, Rumah pagar hitam...',
                        ),
                      ),
                      const SizedBox(height: 18),

                      // CATATAN ATAU PERMINTAAN KHUSUS (OPSIONAL)
                      _webFieldLabel('CATATAN ATAU PERMINTAAN KHUSUS (OPSIONAL)'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText:
                              'Contoh: AC bocor, layar smartphone pecah, atau baterai cepat habis...',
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

                      // TOMBOL KEMBALI & BUAT PEMESANAN (persis Web)
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: OutlinedButton.icon(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.of(context).maybePop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 42),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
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
                              onPressed: _isSubmitting ? null : _submit,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 42),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              icon: _isSubmitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                            Colors.white),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16),
                              label: Text(
                                _isSubmitting
                                    ? 'Mengirim...'
                                    : 'Buat Pemesanan',
                                style: const TextStyle(fontSize: 13),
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

          // 3. KARTU INFORMASI PENTING (persis Web)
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
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: AppColors.blue400),
                    const SizedBox(width: 8),
                    Text(
                      'Informasi Penting',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Jadwal Layanan:',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context))),
                const SizedBox(height: 4),
                Text(
                  'Pastikan memilih tanggal dan waktu sesuai ketersediaan Anda. Teknisi kami akan datang tepat waktu.',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryOf(context),
                      height: 1.4),
                ),
                Divider(height: 22, color: AppColors.borderOf(context)),
                Text('Catatan Penting:',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context))),
                const SizedBox(height: 4),
                Text(
                  'Semakin detail catatan Anda, semakin baik teknisi kami dapat mempersiapkan diri.',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryOf(context),
                      height: 1.4),
                ),
                Divider(height: 22, color: AppColors.borderOf(context)),
                Text('Proses Pemesanan:',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context))),
                const SizedBox(height: 6),
                Text(
                  '1. Buat pemesanan (status: Pending)\n'
                  '2. Admin konfirmasi (status: Confirmed)\n'
                  '3. Invoice dikirim untuk pembayaran\n'
                  '4. Teknisi datang sesuai jadwal\n'
                  '5. Pembayaran diselesaikan',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryOf(context),
                      height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. KARTU PERTANYAAN? (persis Web)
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
                    const Icon(Icons.help_outline_rounded,
                        size: 18, color: AppColors.blue400),
                    const SizedBox(width: 8),
                    Text(
                      'Pertanyaan?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Jika ada pertanyaan, hubungi admin melalui dashboard atau whatsapp kami.',
                  style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondaryOf(context),
                      height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _webFieldLabel(String text, {bool required = false}) {
    return Builder(
      builder: (context) => RichText(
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
      ),
    );
  }

  Widget _bookingProgress() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _progressStep(1, 'Layanan', _selectedService != null),
          _progressLine(_selectedService != null),
          _progressStep(2, 'Teknisi', _selectedTechnician != null),
          _progressLine(_selectedDate != null && _selectedTime != null),
          _progressStep(3, 'Waktu', _selectedDate != null && _selectedTime != null),
          _progressLine(_locationController.text.trim().isNotEmpty),
          _progressStep(4, 'Lokasi', _locationController.text.trim().isNotEmpty),
        ],
      ),
    );
  }

  Widget _progressStep(int step, String label, bool isDone) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: isDone ? AppColors.primary : AppColors.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone ? AppColors.primary : AppColors.border,
              width: 1.5,
            ),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text(
                    '$step',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isDone ? FontWeight.bold : FontWeight.w500,
            color: isDone ? AppColors.primaryDark : AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _progressLine(bool isDone) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 14, left: 4, right: 4),
        color: isDone ? AppColors.primary : AppColors.border,
      ),
    );
  }

  Widget _renderServiceCard(ServiceItem service) {
    final isSelected = _selectedService?.id == service.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primaryLight : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => _selectedService = service),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 2),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                    width: isSelected ? 6 : 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            service.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppColors.primaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(service.price),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (service.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        service.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white
                                : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            'Estimasi ${service.durationMinutes} menit',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (service.category.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              service.category,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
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
        ),
      ),
    );
  }
}
