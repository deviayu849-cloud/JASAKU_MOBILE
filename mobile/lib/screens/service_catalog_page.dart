import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/service_item.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_empty_state.dart';
import 'order_page.dart';

/// Katalog Layanan Tersedia — diselaraskan dengan tampilan Web JASAKU.
class ServiceCatalogPage extends StatefulWidget {
  final String initialCategory;
  final VoidCallback? onCreated;
  final Future<List<ServiceItem>> Function()? servicesLoader;
  final bool embedded;

  const ServiceCatalogPage({
    super.key,
    this.initialCategory = 'Semua',
    this.onCreated,
    this.servicesLoader,
    this.embedded = false,
  });

  @override
  State<ServiceCatalogPage> createState() => _ServiceCatalogPageState();
}

class _ServiceCatalogPageState extends State<ServiceCatalogPage> {
  final _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<ServiceItem> _services = [];
  late String _category;
  String _query = '';
  String _sortBy = 'latest';

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = widget.servicesLoader != null
          ? await widget.servicesLoader!()
          : await ApiService.getServices();
      if (!mounted) return;
      setState(() {
        _services = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<ServiceItem> get _filtered {
    final q = _query.trim().toLowerCase();
    final list = _services.where((s) {
      final matchCategory = _category == 'Semua' ||
          s.category.toLowerCase() == _category.toLowerCase();
      final matchQuery = q.isEmpty ||
          s.name.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q);
      return matchCategory && matchQuery;
    }).toList();

    switch (_sortBy) {
      case 'price_asc':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_desc':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'name_asc':
        list.sort((a, b) => a.name.compareTo(b.name));
        break;
      default:
        // Terbaru (default order from backend / id desc)
        list.sort((a, b) => b.id.compareTo(a.id));
        break;
    }
    return list;
  }

  String get _sectionTitle {
    if (_category == 'AC') return 'Semua Jasa AC';
    if (_category == 'Gadget') return 'Semua Jasa Gadget';
    return 'Semua Layanan';
  }

  IconData _iconFor(ServiceItem s) {
    final name = s.name.toLowerCase();
    if (s.category == 'Gadget') {
      if (name.contains('laptop')) return Icons.laptop_mac_rounded;
      if (name.contains('baterai')) return Icons.battery_charging_full_rounded;
      return Icons.smartphone_rounded;
    }
    if (s.category == 'AC') return Icons.ac_unit_rounded;
    return Icons.build_rounded;
  }

  Color _accent(ServiceItem s) =>
      s.category == 'Gadget' ? const Color(0xFF8B5CF6) : AppColors.primary;

  Future<void> _order({ServiceItem? service}) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) => Scaffold(
          backgroundColor: AppColors.bg(routeContext),
          appBar: AppBar(
            titleSpacing: 0,
            title: const JasakuBrandLogo(),
            actions: const [ThemeToggleButton(), SizedBox(width: 8)],
          ),
          body: OrderPage(
            initialServiceId: service?.id,
            onCreated: () => Navigator.of(routeContext).pop(true),
          ),
        ),
      ),
    );
    if (created == true && mounted) {
      if (!widget.embedded) {
        Navigator.of(context).pop();
      }
      widget.onCreated?.call();
    }
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _category = 'Semua';
      _query = '';
      _sortBy = 'latest';
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          // 1. HEADER: Layanan Tersedia + Pesan Sekarang
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Layanan Tersedia',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jelajahi dan pilih layanan yang sesuai kebutuhan Anda',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => _order(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 38),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Pesan Sekarang',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppColors.borderOf(context)),
          const SizedBox(height: 16),

          // 2. KARTU KATEGORI (Jasa AC & Jasa Gadget)
          _categorySelectorCard(
            categoryKey: 'AC',
            title: 'Jasa AC',
            subtitle: 'Lihat semua layanan AC',
            icon: Icons.ac_unit_rounded,
            gradientColors: const [Color(0xFF2563EB), Color(0xFF60A5FA)],
          ),
          const SizedBox(height: 10),
          _categorySelectorCard(
            categoryKey: 'Gadget',
            title: 'Jasa Gadget',
            subtitle: 'Lihat semua layanan gadget',
            icon: Icons.smartphone_rounded,
            gradientColors: const [Color(0xFF7C3AED), Color(0xFFA78BFA)],
          ),
          const SizedBox(height: 16),

          // 3. FILTER & PENCARIAN
          _filterBarCard(context),
          const SizedBox(height: 20),

          // 4. JUDUL SECTION (Semua Jasa AC / Semua Jasa Gadget / Semua Layanan)
          Text(
            _sectionTitle,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 12),

          // 5. DAFTAR LAYANAN
          _buildServiceList(),
        ],
      ),
    );

    if (widget.embedded) {
      return Container(
        color: AppColors.bg(context),
        child: body,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: body,
    );
  }

  Widget _categorySelectorCard({
    required String categoryKey,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> gradientColors,
  }) {
    final isSelected = _category.toLowerCase() == categoryKey.toLowerCase();
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _category = categoryKey),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppColors.brandBlue(context)
                : AppColors.borderOf(context),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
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
            Icon(
              Icons.chevron_right_rounded,
              color: isSelected
                  ? AppColors.brandBlue(context)
                  : AppColors.textMutedOf(context),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterBarCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textPrimaryOf(context),
            ),
            decoration: InputDecoration(
              hintText: 'Cari layanan...',
              hintStyle: TextStyle(
                fontSize: 13.5,
                color: AppColors.textMutedOf(context),
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textMutedOf(context),
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: AppColors.surfaceOf(context),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortBy,
                      isExpanded: true,
                      dropdownColor: AppColors.cardOf(context),
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondaryOf(context),
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimaryOf(context),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'latest', child: Text('Terbaru')),
                        DropdownMenuItem(
                            value: 'price_asc', child: Text('Harga Terendah')),
                        DropdownMenuItem(
                            value: 'price_desc',
                            child: Text('Harga Tertinggi')),
                        DropdownMenuItem(
                            value: 'name_asc', child: Text('Nama A-Z')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _sortBy = v);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text(
                    'Hapus Filter',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: AppColors.textSecondaryOf(context),
                    side: BorderSide(color: AppColors.borderOf(context)),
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
    );
  }

  Widget _buildServiceList() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return AppEmptyState(
        icon: Icons.wifi_off_rounded,
        title: 'Gagal Memuat Layanan',
        description: 'Periksa koneksi internet Anda lalu coba lagi.',
        actionLabel: 'Coba Lagi',
        onAction: _load,
      );
    }
    final items = _filtered;
    if (items.isEmpty) {
      return const AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'Layanan Tidak Ditemukan',
        description: 'Coba kata kunci lain atau pilih kategori yang berbeda.',
      );
    }
    return Column(
      children: items
          .map((service) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _serviceCard(service),
              ))
          .toList(),
    );
  }

  Widget _serviceCard(ServiceItem service) {
    final accent = _accent(service);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _order(service: service),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.cardOf(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderOf(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header visual area (selaras kartu layanan Web)
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                border: Border(
                  bottom: BorderSide(color: AppColors.borderOf(context)),
                ),
              ),
              child: Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(_iconFor(service), size: 30, color: accent),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                  if (service.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      service.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textSecondaryOf(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatRupiah(service.price),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.brandBlue(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: AppColors.textMutedOf(context),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${service.durationMinutes} menit',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textMutedOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _order(service: service),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Pesan',
                          style: TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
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
