import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../services/api_service.dart';
import 'otp_verification_screen.dart';

class RegisterTechnicianScreen extends StatefulWidget {
  const RegisterTechnicianScreen({super.key});

  @override
  State<RegisterTechnicianScreen> createState() =>
      _RegisterTechnicianScreenState();
}

class _RegisterTechnicianScreenState extends State<RegisterTechnicianScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _specializationController = TextEditingController(text: 'AC');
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
    _specializationController.dispose();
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
      final result = await ApiService.registerTechnician(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmPasswordController.text,
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        specialization: _specializationController.text.trim().isEmpty
            ? 'AC'
            : _specializationController.text.trim(),
      );

      if (!mounted) return;

      if (result.otpRequired) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OtpVerificationScreen(
              email: result.email,
              role: 'technician',
              initialDebugOtp: result.debugOtp,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun mitra teknisi berhasil dibuat! Silakan masuk.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.of(context).pop();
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
    final currentSpec = (_specializationController.text == 'Gadget' ||
            _specializationController.text == 'AC')
        ? _specializationController.text
        : 'AC';

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        title: const Text('Daftar Mitra Teknisi'),
        actions: const [
          ThemeToggleButton(),
          SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardOf(context),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(
                          color: AppColors.borderOf(context),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Informasi Profil Mitra',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Nama Lengkap',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Nama lengkap wajib diisi.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline, size: 20),
                            ),
                            validator: _emailValidator,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Nomor Telepon / WhatsApp',
                              prefixIcon: Icon(Icons.phone_outlined, size: 20),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Nomor telepon wajib diisi.'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: currentSpec,
                            decoration: const InputDecoration(
                              labelText: 'Spesialisasi / Keahlian',
                              prefixIcon: Icon(Icons.build_outlined, size: 20),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'AC',
                                child: Text('Teknisi AC'),
                              ),
                              DropdownMenuItem(
                                value: 'Gadget',
                                child: Text('Teknisi Gadget'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _specializationController.text = val;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _addressController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Alamat Domisili Operasional',
                              prefixIcon:
                                  Icon(Icons.location_on_outlined, size: 20),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Alamat wajib diisi.'
                                : null,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Keamanan Akun',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryOf(context),
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: _passwordValidator,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            decoration: InputDecoration(
                              labelText: 'Konfirmasi Password',
                              prefixIcon:
                                  const Icon(Icons.lock_outline, size: 20),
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
                            validator: (value) {
                              if (value != _passwordController.text) {
                                return 'Konfirmasi password tidak cocok.';
                              }
                              return _passwordValidator(value);
                            },
                          ),
                          const SizedBox(height: 18),

                          // KODE KEAMANAN (CAPTCHA) — sama persis dengan Daftar Pengguna
                          Text(
                            'KODE KEAMANAN (CAPTCHA)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: AppColors.textSecondaryOf(context),
                            ),
                          ),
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
                                      color: AppColors.borderOf(context),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: CustomPaint(
                                    painter: _TechCaptchaPainter(_captchaCode),
                                    child: Center(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        children:
                                            _buildCaptchaChars(_captchaCode),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _isLoading ? null : _refreshCaptcha,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 16,
                                ),
                                label: const Text('Ganti'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 50),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  foregroundColor:
                                      AppColors.textPrimaryOf(context),
                                  side: BorderSide(
                                    color: AppColors.borderOf(context),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _captchaController,
                            textCapitalization: TextCapitalization.characters,
                            maxLength: 5,
                            style: TextStyle(
                              fontSize: 14.5,
                              letterSpacing: 1.8,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimaryOf(context),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Masukkan 5 kode di atas',
                              hintStyle: TextStyle(
                                fontSize: 13.5,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMutedOf(context),
                              ),
                              counterText: '',
                              filled: true,
                              fillColor: AppColors.surfaceOf(context),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: AppColors.borderOf(context),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: AppColors.borderOf(context),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: AppColors.brandBlue(context),
                                ),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.trim().length != 5)
                                    ? 'Masukkan 5 karakter kode CAPTCHA'
                                    : null,
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: _isLoading ? null : _register,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor:
                                          AlwaysStoppedAnimation(Colors.white),
                                    ),
                                  )
                                : const Text(
                                    'Daftar Mitra Teknisi',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
    if (!value.contains('@') || !value.contains('.')) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    if (value.length < 8) return 'Password minimal 8 karakter.';
    return null;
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

class _TechCaptchaPainter extends CustomPainter {
  final String seed;
  _TechCaptchaPainter(this.seed);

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
  bool shouldRepaint(covariant _TechCaptchaPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
