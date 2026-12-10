import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'register_technician_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _openRegister(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(sheetContext),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(
              top: BorderSide(color: AppColors.borderOf(sheetContext)),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderOf(sheetContext),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Daftar Akun JASAKU',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimaryOf(sheetContext),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih jenis akun yang ingin Anda daftarkan',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondaryOf(sheetContext),
                  ),
                ),
                const SizedBox(height: 16),
                _registerRoleOption(
                  sheetContext,
                  icon: Icons.person_outline_rounded,
                  color: AppColors.primary,
                  title: 'Daftar sebagai Customer',
                  subtitle:
                      'Pesan layanan servis AC & Gadget dari teknisi profesional',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _registerRoleOption(
                  sheetContext,
                  icon: Icons.work_outline_rounded,
                  color: const Color(0xFFF59E0B),
                  title: 'Daftar sebagai Teknisi',
                  subtitle:
                      'Bergabung sebagai mitra penyedia jasa AC & Gadget',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegisterTechnicianScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _registerRoleOption(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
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
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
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
                      height: 1.35,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMutedOf(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: Column(
          children: [
            // 1. TOP NAVBAR (persis Web: JASAKU + Masuk + Daftar Gratis)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                border: Border(
                  bottom: BorderSide(color: AppColors.borderOf(context)),
                ),
              ),
              child: Row(
                children: [
                  const JasakuBrandLogo(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 34,
                              height: 34,
                              child: ThemeToggleButton(),
                            ),
                            const SizedBox(width: 4),
                            TextButton(
                              onPressed: () => _openLogin(context),
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    AppColors.textSecondaryOf(context),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                minimumSize: const Size(0, 34),
                              ),
                              child: const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            ElevatedButton(
                              onPressed: () => _openRegister(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 34),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Daftar Gratis',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. KONTEN LANDING PAGE
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // HERO SECTION
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color:
                                    AppColors.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.build_rounded,
                                    size: 13,
                                    color: AppColors.brandBlue(context)),
                                const SizedBox(width: 6),
                                Text(
                                  'LAYANAN AC & GADGET PROFESIONAL',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: AppColors.brandBlue(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: -0.8,
                              color: AppColors.textPrimaryOf(context),
                            ),
                            children: const [
                              TextSpan(text: 'Rumah Nyaman,\n'),
                              TextSpan(
                                text: 'Gadget Lancar',
                                style: TextStyle(color: AppColors.blue400),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Servis AC dan gadget oleh teknisi berpengalaman. Dari perawatan AC hingga perbaikan smartphone dan laptop, dengan harga transparan dan garansi layanan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.5,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // TOMBOL HERO: Pesan Sekarang + Daftar Gratis
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _openLogin(context),
                                icon: const Icon(Icons.event_available_rounded,
                                    size: 16),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Pesan Sekarang',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openRegister(context),
                                icon: const Icon(Icons.person_add_outlined,
                                    size: 16),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Daftar Gratis',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  foregroundColor:
                                      AppColors.textPrimaryOf(context),
                                  side: BorderSide(
                                      color: AppColors.borderOf(context)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),

                        // STATISTIK HERO (5.000+ | 200+ | 98%)
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _heroStat(
                                    context, '5.000+', 'Pelanggan Puas'),
                              ),
                              VerticalDivider(
                                  width: 1, color: AppColors.borderOf(context)),
                              Expanded(
                                child:
                                    _heroStat(context, '200+', 'Teknisi Aktif'),
                              ),
                              VerticalDivider(
                                  width: 1, color: AppColors.borderOf(context)),
                              Expanded(
                                child: _heroStat(
                                    context, '98%', 'Tingkat Kepuasan'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 44),

                        // SECTION 2: LAYANAN KAMI
                        Text(
                          'LAYANAN KAMI',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            color: AppColors.brandBlue(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Solusi AC & Gadget\nAnda di Satu Tempat',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            letterSpacing: -0.5,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Dari perawatan AC hingga perbaikan smartphone dan laptop, kami siap membantu dengan teknisi profesional.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 20),

                        _serviceCard(
                          context,
                          icon: Icons.handyman_outlined,
                          color: AppColors.primary,
                          title: 'Servis & Perawatan',
                          desc:
                              'Perawatan rutin AC untuk menjaga performa optimal dan memperpanjang usia unit AC Anda.',
                        ),
                        const SizedBox(height: 10),
                        _serviceCard(
                          context,
                          icon: Icons.build_outlined,
                          color: AppColors.success,
                          title: 'Perbaikan Kerusakan',
                          desc:
                              'Diagnosa cepat dan penanganan berbagai jenis kerusakan AC oleh teknisi berpengalaman.',
                        ),
                        const SizedBox(height: 10),
                        _serviceCard(
                          context,
                          icon: Icons.ac_unit_rounded,
                          color: const Color(0xFF06B6D4),
                          title: 'Isi Freon',
                          desc:
                              'Pengisian freon dengan freon berkualitas tinggi untuk mengembalikan dinginnya AC Anda.',
                        ),
                        const SizedBox(height: 10),
                        _serviceCard(
                          context,
                          icon: Icons.home_repair_service_outlined,
                          color: const Color(0xFFF59E0B),
                          title: 'Instalasi AC',
                          desc:
                              'Pemasangan AC baru dengan instalasi yang rapi, aman, dan sesuai standar pabrik.',
                        ),
                        const SizedBox(height: 10),
                        _serviceCard(
                          context,
                          icon: Icons.water_drop_outlined,
                          color: AppColors.danger,
                          title: 'Cuci AC',
                          desc:
                              'Pembersihan menyeluruh filter dan unit AC untuk udara lebih bersih dan dingin maksimal.',
                        ),
                        const SizedBox(height: 10),
                        _serviceCard(
                          context,
                          icon: Icons.smartphone_rounded,
                          color: const Color(0xFF06B6D4),
                          title: 'Servis Gadget',
                          desc:
                              'Perbaikan layar, baterai, dan kerusakan lain untuk smartphone, tablet, dan laptop Anda.',
                        ),
                        const SizedBox(height: 44),

                        // SECTION 3: MENGAPA KAMI
                        Text(
                          'MENGAPA KAMI',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                            color: AppColors.brandBlue(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kepercayaan Anda,\nPrioritas Utama Kami',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            letterSpacing: -0.5,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 20),

                        _whyItem(
                          context,
                          num: '01',
                          title: 'Teknisi Tersertifikasi',
                          desc:
                              'Semua teknisi kami telah melalui pelatihan ketat dan memiliki sertifikasi resmi dari lembaga terpercaya.',
                        ),
                        const SizedBox(height: 16),
                        _whyItem(
                          context,
                          num: '02',
                          title: 'Harga Transparan',
                          desc:
                              'Estimasi harga diberikan sebelum pekerjaan dimulai. Tidak ada biaya tersembunyi atau kejutan tagihan.',
                        ),
                        const SizedBox(height: 16),
                        _whyItem(
                          context,
                          num: '03',
                          title: 'Respons Cepat',
                          desc:
                              'Teknisi kami siap hadir dalam waktu 1-2 jam setelah pemesanan dikonfirmasi di area layanan kami.',
                        ),
                        const SizedBox(height: 16),
                        _whyItem(
                          context,
                          num: '04',
                          title: 'Bergaransi',
                          desc:
                              'Setiap pekerjaan kami disertai garansi layanan sehingga Anda tidak perlu khawatir jika ada masalah.',
                        ),
                        const SizedBox(height: 36),

                        // SECTION 4: CTA BANNER BIRU
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 28),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1D4ED8), Color(0xFF2563EB)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'AC Nyaman, Gadget Kembali Lancar',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Pesan layanan AC atau gadget sekarang. Teknisi kami siap membantu dengan layanan profesional dan harga transparan.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: () => _openLogin(context),
                                icon: const Icon(Icons.event_available_rounded,
                                    size: 17),
                                label: const Text(
                                  'Pesan Sekarang',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.18),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  minimumSize: const Size(0, 44),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 22),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.35),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),

                        // 5. FOOTER
                        Divider(color: AppColors.borderOf(context)),
                        const SizedBox(height: 16),
                        const Center(child: JasakuBrandLogo()),
                        const SizedBox(height: 10),
                        Text(
                          'Tentang Kami  •  Layanan  •  Kebijakan Privasi  •  Syarat & Ketentuan  •  Hubungi Kami',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '© 2026 JASAKU. Semua hak dilindungi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(BuildContext context, String value, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textMutedOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serviceCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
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
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.textSecondaryOf(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _whyItem(
    BuildContext context, {
    required String num,
    required String title,
    required String desc,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          num,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimaryOf(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          desc,
          style: TextStyle(
            fontSize: 13,
            height: 1.45,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
      ],
    );
  }
}
