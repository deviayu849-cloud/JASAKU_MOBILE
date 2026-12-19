import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_theme.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import 'customer_dashboard.dart';
import 'otp_verification_screen.dart';
import 'register_screen.dart';
import 'register_technician_screen.dart';
import 'technician_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _rememberEmailKey = 'jasaku_remember_email';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _captchaController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  late String _captchaCode;

  @override
  void initState() {
    super.initState();
    _captchaCode = _generateCaptcha();
    _loadRememberedEmail();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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

  Future<void> _loadRememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString(_rememberEmailKey);
    if (savedEmail != null && savedEmail.isNotEmpty && mounted) {
      setState(() {
        _emailController.text = savedEmail;
        _rememberMe = true;
      });
    }
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final captcha = _captchaController.text.trim().toUpperCase();

    if (email.isEmpty || password.isEmpty) {
      _showError('Email dan kata sandi wajib diisi.');
      return;
    }

    if (captcha != _captchaCode) {
      _showError('Kode keamanan (CAPTCHA) tidak sesuai. Silakan coba lagi.');
      _refreshCaptcha();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString(_rememberEmailKey, email);
    } else {
      await prefs.remove(_rememberEmailKey);
    }

    await _runAuth(() => ApiService.login(email, password));
  }

  Future<void> _loginWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(
        scopes: ['email'],
        serverClientId:
            '973984947381-p1io9gn1rqlqdfn0h1m6k0gl0jev5uuf.apps.googleusercontent.com',
      );
      await googleSignIn.signOut();
      final account = await googleSignIn.signIn();
      if (account == null) return;
      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null || idToken.isEmpty) {
        _showError('Token Google tidak tersedia. Periksa konfigurasi OAuth.');
        return;
      }

      await _runAuth(() => ApiService.googleLoginMobile(
          account.email, account.displayName ?? 'User', idToken));
    } catch (e) {
      _showError(e.toString());
    }
  }

  Future<void> _runAuth(Future<AuthResult> Function() action) async {
    setState(() => _isLoading = true);

    try {
      final result = await action();

      try {
        await NotificationService.syncFcmToken();
        debugPrint('Sinkronisasi FCM setelah login selesai.');
      } catch (e) {
        debugPrint('Gagal sinkronisasi FCM setelah login: $e');
      }

      if (!mounted) return;
      _goToDashboard(result.user);
    } on OtpRequiredException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            email: e.email,
            initialDebugOtp: e.debugOtp,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
      _refreshCaptcha();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToDashboard(User user) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) {
          if (user.isTechnician) {
            return TechnicianDashboard(initialUser: user);
          }
          return CustomerDashboard(initialUser: user);
        },
      ),
    );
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

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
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
            // 1. TOP NAVBAR (persis Web: JASAKU + Daftar + Penyedia Jasa + Tema)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                border: Border(
                  bottom: BorderSide(color: AppColors.borderOf(context)),
                ),
              ),
              child: Row(
                children: [
                  const JasakuBrandLogo(),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: _isLoading
                                  ? null
                                  : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterScreen(),
                                        ),
                                      ),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.person_add_outlined,
                                        size: 13.5,
                                        color:
                                            AppColors.textSecondaryOf(context)),
                                    const SizedBox(width: 3),
                                    Text(
                                      'Daftar',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            AppColors.textSecondaryOf(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            InkWell(
                              onTap: _isLoading
                                  ? null
                                  : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterTechnicianScreen(),
                                        ),
                                      ),
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.work_outline_rounded,
                                        size: 13.5, color: Color(0xFFF59E0B)),
                                    SizedBox(width: 3),
                                    Text(
                                      'Penyedia Jasa',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const SizedBox(
                              width: 34,
                              height: 34,
                              child: ThemeToggleButton(),
                            ),
                          ],
                        ),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // HERO BADGE + HEADLINE (persis Web kiri)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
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
                                  'SERVIS AC & GADGET PROFESIONAL',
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
                              TextSpan(text: 'Rumah Nyaman,\n'),
                              TextSpan(
                                text: 'Gadget Lancar',
                                style: TextStyle(color: AppColors.blue400),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Dapatkan layanan servis AC dan perbaikan gadget profesional dari teknisi berpengalaman dengan respons cepat dan harga terjangkau.',
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.45,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // 3. KARTU FORM LOGIN (persis Web kanan)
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
                                    Icons.login_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Selamat Datang',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Masuk untuk kelola pemesanan dan layanan Anda',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondaryOf(context),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // EMAIL ADDRESS
                              _fieldLabel(context, 'EMAIL ADDRESS'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                                decoration:
                                    _inputDeco(context, 'nama@example.com'),
                              ),
                              const SizedBox(height: 14),

                              // KATA SANDI
                              _fieldLabel(context, 'KATA SANDI'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textPrimaryOf(context),
                                ),
                                decoration:
                                    _inputDeco(context, '••••••••').copyWith(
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
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.borderOf(context)),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: CustomPaint(
                                        painter:
                                            _LoginCaptchaPainter(_captchaCode),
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
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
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
                                onSubmitted: (_) => _login(),
                              ),
                              const SizedBox(height: 6),

                              // INGAT SAYA
                              Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _rememberMe,
                                      onChanged: (v) => setState(
                                          () => _rememberMe = v ?? false),
                                      activeColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setState(
                                        () => _rememberMe = !_rememberMe),
                                    child: Text(
                                      'Ingat saya',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color:
                                            AppColors.textSecondaryOf(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // TOMBOL MASUK SEKARANG
                              ElevatedButton.icon(
                                onPressed: _isLoading ? null : _login,
                                icon: _isLoading
                                    ? const SizedBox.shrink()
                                    : const Icon(Icons.login_rounded, size: 18),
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
                                        'Masuk Sekarang',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // DIVIDER: Atau lanjutkan dengan
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                        color: AppColors.borderOf(context)),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10),
                                    child: Text(
                                      'Atau lanjutkan dengan',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMutedOf(context),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                        color: AppColors.borderOf(context)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              // 3 SOCIAL BUTTONS (Google, Facebook, GitHub)
                              Row(
                                children: [
                                  Expanded(
                                    child: _socialBtn(
                                      context,
                                      icon: Icons.g_mobiledata_rounded,
                                      label: 'Google',
                                      onTap: _isLoading
                                          ? null
                                          : _loginWithGoogle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _socialBtn(
                                      context,
                                      icon: Icons.facebook_rounded,
                                      label: 'Facebook',
                                      onTap: _isLoading
                                          ? null
                                          : () => _showInfo(
                                              'Gunakan Google atau Email untuk masuk di aplikasi mobile.'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _socialBtn(
                                      context,
                                      icon: Icons.code_rounded,
                                      label: 'GitHub',
                                      onTap: _isLoading
                                          ? null
                                          : () => _showInfo(
                                              'Gunakan Google atau Email untuk masuk di aplikasi mobile.'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // LINKS BAWAH CARD
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Belum punya akun? ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _isLoading
                                        ? null
                                        : () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const RegisterScreen(),
                                              ),
                                            ),
                                    child: Text(
                                      'Daftar sekarang',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.brandBlue(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Daftar sebagai teknisi? ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondaryOf(context),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _isLoading
                                        ? null
                                        : () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const RegisterTechnicianScreen(),
                                              ),
                                            ),
                                    child: Text(
                                      'Klik di sini',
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
                        const SizedBox(height: 22),

                        // 4. 4 KARTU KEUNGGULAN (persis Web kiri bawah)
                        _featureCard(
                          context,
                          icon: Icons.verified_user_outlined,
                          color: AppColors.primary,
                          title: 'Teknisi Profesional & Tersertifikasi',
                        ),
                        const SizedBox(height: 10),
                        _featureCard(
                          context,
                          icon: Icons.schedule_rounded,
                          color: const Color(0xFF06B6D4),
                          title: 'Tersedia 24/7 untuk Kebutuhan Anda',
                        ),
                        const SizedBox(height: 10),
                        _featureCard(
                          context,
                          icon: Icons.local_offer_outlined,
                          color: const Color(0xFFF59E0B),
                          title: 'Harga Transparan Tanpa Biaya Tersembunyi',
                        ),
                        const SizedBox(height: 10),
                        _featureCard(
                          context,
                          icon: Icons.thumb_up_outlined,
                          color: AppColors.success,
                          title: 'Jaminan Kepuasan dari Ribuan Pelanggan',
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

  Widget _socialBtn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        foregroundColor: AppColors.textPrimaryOf(context),
        side: BorderSide(color: AppColors.borderOf(context)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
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

class _LoginCaptchaPainter extends CustomPainter {
  final String seed;
  _LoginCaptchaPainter(this.seed);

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
  bool shouldRepaint(covariant _LoginCaptchaPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
