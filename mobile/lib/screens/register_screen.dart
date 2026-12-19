import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'otp_verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _captchaController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  late String _captchaCode;

  @override
  void initState() {
    super.initState();
    _captchaCode = _generateCaptcha();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  String _generateCaptcha() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = math.Random.secure();
    return List.generate(5, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  void _refreshCaptcha() {
    setState(() {
      _captchaCode = _generateCaptcha();
      _captchaController.clear();
    });
  }

  void _openLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_captchaController.text.trim().toUpperCase() != _captchaCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Kode keamanan (CAPTCHA) tidak sesuai. Silakan coba lagi.'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
      _refreshCaptcha();
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
      );

      if (!mounted) return;

      if (result.otpRequired) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerificationScreen(
              email: result.email,
              role: 'customer',
              initialDebugOtp: result.debugOtp,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat! Silakan masuk.'),
            backgroundColor: AppColors.success,
          ),
        );
        _openLogin();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
      _refreshCaptcha();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: SafeArea(
        child: Column(
          children: [
            // 1. TOP NAVBAR (persis Web: JASAKU + Tema + Masuk)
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
                  const Spacer(),
                  const SizedBox(
                    width: 34,
                    height: 34,
                    child: ThemeToggleButton(),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: _isLoading ? null : _openLogin,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondaryOf(context),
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
                ],
              ),
            ),

            // 2. KONTEN UTAMA
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // HERO SECTION (persis Web kiri)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.person_add_outlined,
                                      size: 13,
                                      color: AppColors.brandBlue(context)),
                                  const SizedBox(width: 6),
                                  Text(
                                    'BERGABUNG DENGAN JASAKU',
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
                          const SizedBox(height: 12),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                letterSpacing: -0.6,
                                color: AppColors.textPrimaryOf(context),
                              ),
                              children: const [
                                TextSpan(text: 'Mulai Langkah\n'),
                                TextSpan(
                                  text: 'Lebih Nyaman',
                                  style: TextStyle(color: AppColors.blue400),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Buat akun gratis untuk menikmati kemudahan pemesanan servis AC dan gadget dari teknisi profesional kapan saja, di mana saja.',
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // 3. CARD FORM DAFTAR AKUN BARU (persis Web kanan)
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: AppColors.cardOf(context),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.borderOf(context),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.primary,
                                          AppColors.blue400
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.35),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.person_add_alt_1_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Daftar Akun Baru',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Lengkapi data di bawah untuk membuat akun',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // NAMA LENGKAP
                                _fieldLabel(context, 'NAMA LENGKAP'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _nameController,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration:
                                      _inputDeco(context, 'Budi Santoso'),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Nama lengkap wajib diisi'
                                          : null,
                                ),
                                const SizedBox(height: 14),

                                // EMAIL ADDRESS
                                _fieldLabel(context, 'EMAIL ADDRESS'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration:
                                      _inputDeco(context, 'nama@example.com'),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Email wajib diisi';
                                    }
                                    if (!v.contains('@')) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                // NOMOR TELEPON
                                _fieldLabel(context, 'NOMOR TELEPON'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration:
                                      _inputDeco(context, '0812 3456 7890'),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Nomor telepon wajib diisi'
                                          : null,
                                ),
                                const SizedBox(height: 14),

                                // ALAMAT
                                _fieldLabel(context, 'ALAMAT'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _addressController,
                                  maxLines: 3,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration:
                                      _inputDeco(context, 'Jl. Raya ...'),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Alamat wajib diisi'
                                          : null,
                                ),
                                const SizedBox(height: 14),

                                // KATA SANDI
                                _fieldLabel(context, 'KATA SANDI'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: _inputDeco(context, '••••••••')
                                      .copyWith(
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () => setState(() =>
                                          _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'Kata sandi wajib diisi';
                                    }
                                    if (v.length < 8) {
                                      return 'Minimal 8 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                // KONFIRMASI KATA SANDI
                                _fieldLabel(context, 'KONFIRMASI KATA SANDI'),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirmPassword,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: _inputDeco(context, '••••••••')
                                      .copyWith(
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirmPassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () => setState(() =>
                                          _obscureConfirmPassword =
                                              !_obscureConfirmPassword),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v != _passwordController.text) {
                                      return 'Konfirmasi kata sandi tidak cocok';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                // KODE KEAMANAN (CAPTCHA)
                                _fieldLabel(context, 'KODE KEAMANAN (CAPTCHA)'),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0F172A),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                              color:
                                                  AppColors.borderOf(context)),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: CustomPaint(
                                          painter: _RegisterCaptchaPainter(
                                              _captchaCode),
                                          child: Center(
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceEvenly,
                                              children: _buildCaptchaChars(
                                                  _captchaCode),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton.icon(
                                      onPressed:
                                          _isLoading ? null : _refreshCaptcha,
                                      icon: const Icon(Icons.refresh_rounded,
                                          size: 16),
                                      label: const Text('Ganti'),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 50),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14),
                                        foregroundColor:
                                            AppColors.textPrimaryOf(context),
                                        side: BorderSide(
                                            color: AppColors.borderOf(context)),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  controller: _captchaController,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  maxLength: 5,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  decoration: _inputDeco(
                                          context, 'Masukkan 5 kode di atas')
                                      .copyWith(counterText: ''),
                                  validator: (v) =>
                                      (v == null || v.trim().length != 5)
                                          ? 'Masukkan 5 karakter kode CAPTCHA'
                                          : null,
                                ),
                                const SizedBox(height: 18),

                                // TOMBOL DAFTAR SEKARANG
                                ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _register,
                                  icon: _isLoading
                                      ? const SizedBox.shrink()
                                      : const Icon(
                                          Icons.person_add_alt_1_rounded,
                                          size: 18),
                                  label: _isLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Daftar Sekarang',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    minimumSize:
                                        const Size(double.infinity, 46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // LINK SUDAH PUNYA AKUN
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Sudah punya akun? ',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color:
                                            AppColors.textSecondaryOf(context),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _isLoading ? null : _openLogin,
                                      child: Text(
                                        'Masuk di sini',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.brandBlue(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 4. 2 KARTU KEUNGGULAN (persis Web kiri bawah)
                          _featureCard(
                            context,
                            icon: Icons.event_available_rounded,
                            color: AppColors.primary,
                            title: 'Pemesanan Praktis & Terjadwal',
                          ),
                          const SizedBox(height: 10),
                          _featureCard(
                            context,
                            icon: Icons.history_rounded,
                            color: AppColors.success,
                            title: 'Riwayat Layanan Tersimpan Rapi',
                          ),
                          const SizedBox(height: 24),

                          // 5. FOOTER
                          Divider(color: AppColors.borderOf(context)),
                          const SizedBox(height: 12),
                          Text(
                            'Tentang Kami  •  Kebijakan Privasi  •  Syarat & Ketentuan  •  Bantuan',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMutedOf(context),
                            ),
                          ),
                          const SizedBox(height: 6),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: AppColors.textSecondaryOf(context),
      ),
    );
  }

  InputDecoration _inputDeco(BuildContext context, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 13.5,
        letterSpacing: 0,
        fontWeight: FontWeight.w400,
        color: AppColors.textMutedOf(context),
      ),
      filled: true,
      fillColor: AppColors.surfaceOf(context),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
    );
  }

  Widget _featureCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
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

  List<Widget> _buildCaptchaChars(String code) {
    const colors = [
      Color(0xFF93C5FD),
      Color(0xFF6EE7B7),
      Color(0xFFFDE047),
      Color(0xFFF9A8D4),
      Color(0xFFC4B5FD),
    ];
    const angles = [-0.16, 0.14, -0.10, 0.16, -0.12];
    final chars = code.split('');
    return List.generate(chars.length, (i) {
      return Transform.rotate(
        angle: angles[i % angles.length],
        child: Text(
          chars[i],
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: colors[i % colors.length],
          ),
        ),
      );
    });
  }
}

class _RegisterCaptchaPainter extends CustomPainter {
  final String seed;
  _RegisterCaptchaPainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed.hashCode);
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        linePaint,
      );
    }
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.18);
    for (var i = 0; i < 16; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        1.2,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RegisterCaptchaPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
