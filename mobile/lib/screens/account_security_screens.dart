import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/user.dart';
import '../services/api_service.dart';

/// Halaman Ubah Email — selaras tampilan Web JASAKU.
class ChangeEmailScreen extends StatefulWidget {
  final User user;
  const ChangeEmailScreen({super.key, required this.user});

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ApiService.updateEmail(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Icon(Icons.mail_outline_rounded,
                    color: AppColors.blue400, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Ubah Email',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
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
                        const Icon(Icons.mail_outline_rounded,
                            size: 18, color: AppColors.blue400),
                        const SizedBox(width: 8),
                        Text(
                          'Ubah Email',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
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
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.info.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  size: 18, color: AppColors.info),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Email saat ini: ${widget.user.email}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.isDark(context)
                                        ? const Color(0xFF67E8F9)
                                        : const Color(0xFF0E7490),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'EMAIL BARU *',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimaryOf(context)),
                          decoration: InputDecoration(
                            hintText: 'contoh@email.com',
                            filled: true,
                            fillColor: AppColors.surfaceOf(context),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Email baru wajib diisi';
                            }
                            if (!v.contains('@')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'KONFIRMASI PASSWORD *',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscure,
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimaryOf(context)),
                          decoration: InputDecoration(
                            hintText: 'Masukkan password Anda',
                            filled: true,
                            fillColor: AppColors.surfaceOf(context),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                  color: AppColors.borderOf(context)),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? 'Password konfirmasi wajib diisi'
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kami butuh password untuk konfirmasi perubahan.',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMutedOf(context)),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: ElevatedButton.icon(
                                onPressed: _isSaving ? null : _submit,
                                icon: const Icon(Icons.check_circle_outline,
                                    size: 16),
                                label: Text(
                                  _isSaving ? 'Menyimpan...' : 'Ubah Email',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.arrow_back_rounded,
                                    size: 16),
                                label: const Text('Kembali'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card Tips Keamanan (persis Web kanan)
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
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
                        const Icon(Icons.shield_outlined,
                            size: 18, color: AppColors.blue400),
                        const SizedBox(width: 8),
                        Text(
                          'Tips Keamanan',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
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
                        _securityTip(context, 'Email Unik',
                            'Email yang Anda masukkan tidak boleh sudah digunakan.'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Konfirmasi Password',
                            'Masukkan password Anda untuk keamanan tambahan.'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Email Valid',
                            'Pastikan email format benar (contoh: user@example.com).'),
                        const SizedBox(height: 12),
                        _securityTip(context, 'Update Immediate',
                            'Perubahan email langsung berlaku setelah dikonfirmasi.'),
                      ],
                    ),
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

  Widget _securityTip(BuildContext context, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check_circle_outline_rounded,
              size: 16, color: AppColors.success),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondaryOf(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Halaman Ubah Password — selaras tampilan Web JASAKU (dengan Lupa Password).
class ChangePasswordScreen extends StatefulWidget {
  final String email;
  const ChangePasswordScreen({super.key, this.email = ''});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ApiService.updatePassword(_currentCtrl.text, _newCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diperbarui!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  InputDecoration _pwdDeco(
          BuildContext context, bool obscure, VoidCallback toggle) =>
      InputDecoration(
        filled: true,
        fillColor: AppColors.surfaceOf(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        suffixIcon: IconButton(
          icon: Icon(obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: toggle,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: AppColors.borderOf(context)),
        ),
      );

  Widget _label(BuildContext context, String text) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: AppColors.textSecondaryOf(context),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        titleSpacing: 0,
        title: const JasakuBrandLogo(),
        actions: const [ThemeToggleButton(), SizedBox(width: 8)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.vpn_key_outlined,
                      color: AppColors.blue400, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ubah Password',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryOf(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Perbarui password akun Anda untuk keamanan',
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
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.cardOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _label(context, 'PASSWORD SAAT INI'),
                      InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ForgotPassword2StepScreen(
                                email: widget.email,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.help_outline_rounded,
                                size: 14, color: AppColors.brandBlue(context)),
                            const SizedBox(width: 4),
                            Text(
                              'Lupa Password?',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brandBlue(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _currentCtrl,
                    obscureText: _obscureCurrent,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(
                        context,
                        _obscureCurrent,
                        () => setState(
                            () => _obscureCurrent = !_obscureCurrent)),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Password saat ini wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'PASSWORD BARU'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _newCtrl,
                    obscureText: _obscureNew,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(context, _obscureNew,
                        () => setState(() => _obscureNew = !_obscureNew)),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Password baru wajib diisi';
                      }
                      if (v.length < 8) return 'Minimal 8 karakter';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  _label(context, 'KONFIRMASI PASSWORD BARU'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _confirmCtrl,
                    obscureText: _obscureConfirm,
                    style: TextStyle(
                        fontSize: 14, color: AppColors.textPrimaryOf(context)),
                    decoration: _pwdDeco(
                        context,
                        _obscureConfirm,
                        () => setState(
                            () => _obscureConfirm = !_obscureConfirm)),
                    validator: (v) {
                      if (v != _newCtrl.text) {
                        return 'Konfirmasi password tidak cocok';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Simpan Password',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: AppColors.textSecondaryOf(context),
                            side:
                                BorderSide(color: AppColors.borderOf(context)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Kembali'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ForgotPassword2StepScreen(
                                    email: widget.email,
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.shield_outlined,
                          size: 16, color: Color(0xFFF59E0B)),
                      label: const Text(
                        'Lupa Password',
                        style: TextStyle(
                          color: Color(0xFFF59E0B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        side: const BorderSide(color: Color(0xFFF59E0B)),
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
    );
  }
}

/// Halaman Lupa Password 2 Tahap Verifikasi (CAPTCHA -> Password Baru) — persis Web.
class ForgotPassword2StepScreen extends StatefulWidget {
  final String email;

  const ForgotPassword2StepScreen({super.key, required this.email});

  @override
  State<ForgotPassword2StepScreen> createState() =>
      _ForgotPassword2StepScreenState();
}

class _ForgotPassword2StepScreenState extends State<ForgotPassword2StepScreen> {
  int _step = 1;
  bool _loadingCaptcha = true;
  bool _isSubmitting = false;

  String _captchaToken = '';
  String _captchaCode = '';
  String _resetToken = '';
  String? _errorText;

  final _captchaCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _loadCaptcha();
  }

  @override
  void dispose() {
    _captchaCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCaptcha() async {
    setState(() {
      _loadingCaptcha = true;
      _errorText = null;
    });
    try {
      final res = await ApiService.getForgotPasswordCaptcha();
      if (!mounted) return;
      setState(() {
        _captchaToken = res['captcha_token']?.toString() ?? '';
        _captchaCode = res['code']?.toString() ?? '';
        _captchaCtrl.clear();
        _loadingCaptcha = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
        _loadingCaptcha = false;
      });
    }
  }

  Future<void> _verifyCaptcha() async {
    final code = _captchaCtrl.text.trim();
    if (code.length != 5) {
      setState(() => _errorText = 'Masukkan 5 karakter kode CAPTCHA di atas.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      final resetToken = await ApiService.verifyForgotPasswordCaptcha(
        captchaToken: _captchaToken,
        captchaCode: code,
      );
      if (!mounted) return;
      setState(() {
        _resetToken = resetToken;
        _step = 2;
        _isSubmitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
        _isSubmitting = false;
      });
      _loadCaptcha();
    }
  }

  Future<void> _submitNewPassword() async {
    final pwd = _newPwdCtrl.text;
    final conf = _confirmPwdCtrl.text;
    if (pwd.length < 8) {
      setState(() => _errorText = 'Password baru minimal 8 karakter.');
      return;
    }
    if (pwd != conf) {
      setState(() => _errorText = 'Konfirmasi password tidak cocok.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    try {
      await ApiService.resetForgotPassword(
        resetToken: _resetToken,
        password: pwd,
        passwordConfirmation: conf,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password baru berhasil disimpan!'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Exception: ', '');
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
          // 1. HEADER: Lupa Password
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
                child: const Icon(Icons.shield_outlined,
                    color: AppColors.blue400, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lupa Password',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    Text(
                      'Atur ulang password akun Anda melalui 2 tahap verifikasi',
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

          // 2. STEPPER CARD (Tahap 1 — Tahap 2)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _stepIndicator(
                    number: 1,
                    title: 'Tahap 1',
                    subtitle: 'Verifikasi CAPTCHA',
                    isActive: _step == 1,
                    isDone: _step > 1,
                  ),
                ),
                Container(
                  width: 22,
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: _step > 1
                      ? AppColors.success
                      : AppColors.borderOf(context),
                ),
                Expanded(
                  child: _stepIndicator(
                    number: 2,
                    title: 'Tahap 2',
                    subtitle: 'Password Baru & Konfirmasi',
                    isActive: _step == 2,
                    isDone: false,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_step == 2) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.4),
                ),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 18, color: AppColors.success),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Verifikasi CAPTCHA berhasil! Silakan masukkan password baru Anda.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (_errorText != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                _errorText!,
                style: const TextStyle(fontSize: 13, color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3. CARD ISI TAHAP 1 ATAU TAHAP 2
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.cardOf(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderOf(context)),
            ),
            child: _step == 1 ? _buildStep1(context) : _buildStep2(context),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _stepIndicator({
    required int number,
    required String title,
    required String subtitle,
    required bool isActive,
    required bool isDone,
  }) {
    final circleColor = isDone
        ? AppColors.success
        : (isActive ? AppColors.primary : Colors.transparent);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: circleColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone
                  ? AppColors.success
                  : (isActive
                      ? AppColors.primary
                      : AppColors.borderOf(context)),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
              : Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isActive
                        ? Colors.white
                        : AppColors.textMutedOf(context),
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: (isActive || isDone)
                      ? AppColors.textPrimaryOf(context)
                      : AppColors.textMutedOf(context),
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.textMutedOf(context),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStep1(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.looks_one_outlined,
                color: AppColors.blue400, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tahap 1: Verifikasi CAPTCHA',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondaryOf(context),
            ),
            children: [
              const TextSpan(
                text:
                    'Masukkan kode keamanan (CAPTCHA) di bawah ini terlebih dahulu sebelum membuat password baru untuk akun ',
              ),
              TextSpan(
                text: widget.email.isEmpty ? 'Anda' : widget.email,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'KODE KEAMANAN (CAPTCHA)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _loadingCaptcha
                    ? const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : CustomPaint(
                        painter: _CaptchaNoisePainter(_captchaCode),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: _buildCaptchaChars(_captchaCode),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: _loadingCaptcha ? null : _loadCaptcha,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Ganti'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 54),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                foregroundColor: AppColors.textPrimaryOf(context),
                side: BorderSide(color: AppColors.borderOf(context)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _captchaCtrl,
          textCapitalization: TextCapitalization.characters,
          maxLength: 5,
          style: TextStyle(
            fontSize: 15,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryOf(context),
          ),
          decoration: InputDecoration(
            counterText: '',
            hintText: 'Masukkan 5 kode di atas',
            hintStyle: TextStyle(
              letterSpacing: 0,
              fontWeight: FontWeight.w400,
              color: AppColors.textMutedOf(context),
            ),
            filled: true,
            fillColor: AppColors.surfaceOf(context),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                onPressed:
                    (_isSubmitting || _loadingCaptcha) ? null : _verifyCaptcha,
                icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                label: Text(
                  _isSubmitting ? 'Memverifikasi...' : 'Lanjut ke Tahap 2',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                onPressed:
                    _isSubmitting ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Kembali'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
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
    const angles = [-0.18, 0.14, -0.10, 0.16, -0.12];
    final chars = code.split('');
    return List.generate(chars.length, (i) {
      return Transform.rotate(
        angle: angles[i % angles.length],
        child: Text(
          chars[i],
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: colors[i % colors.length],
            letterSpacing: 1,
          ),
        ),
      );
    });
  }

  Widget _buildStep2(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user_outlined,
                  size: 15, color: AppColors.success),
              SizedBox(width: 6),
              Text(
                'CAPTCHA Terverifikasi',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.looks_two_outlined,
                color: AppColors.blue400, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tahap 2: Buat Password Baru',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textSecondaryOf(context),
            ),
            children: [
              const TextSpan(
                text:
                    'Masukkan password baru minimal 8 karakter beserta konfirmasinya untuk akun ',
              ),
              TextSpan(
                text: widget.email.isEmpty ? 'Anda' : widget.email,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'PASSWORD BARU',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _newPwdCtrl,
          obscureText: _obscureNew,
          style: TextStyle(
              fontSize: 14, color: AppColors.textPrimaryOf(context)),
          decoration: InputDecoration(
            hintText: 'Minimal 8 karakter',
            filled: true,
            fillColor: AppColors.surfaceOf(context),
            suffixIcon: IconButton(
              icon: Icon(_obscureNew
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscureNew = !_obscureNew),
            ),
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
        const SizedBox(height: 16),
        Text(
          'KONFIRMASI PASSWORD BARU',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: AppColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmPwdCtrl,
          obscureText: _obscureConfirm,
          style: TextStyle(
              fontSize: 14, color: AppColors.textPrimaryOf(context)),
          decoration: InputDecoration(
            hintText: 'Ulangi password baru',
            filled: true,
            fillColor: AppColors.surfaceOf(context),
            suffixIcon: IconButton(
              icon: Icon(_obscureConfirm
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
            ),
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
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isSubmitting ? null : _submitNewPassword,
            icon: const Icon(Icons.check_circle_outline, size: 17),
            label: Text(
              _isSubmitting ? 'Menyimpan...' : 'Simpan Password Baru',
              style: const TextStyle(fontWeight: FontWeight.w600),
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
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSubmitting
                    ? null
                    : () {
                        setState(() {
                          _step = 1;
                          _resetToken = '';
                          _errorText = null;
                        });
                        _loadCaptcha();
                      },
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('Ulangi Tahap 1',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  foregroundColor: AppColors.textSecondaryOf(context),
                  side: BorderSide(color: AppColors.borderOf(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed:
                    _isSubmitting ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  foregroundColor: AppColors.textSecondaryOf(context),
                  side: BorderSide(color: AppColors.borderOf(context)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CaptchaNoisePainter extends CustomPainter {
  final String seed;
  _CaptchaNoisePainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed.hashCode);
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.1;
    for (var i = 0; i < 4; i++) {
      canvas.drawLine(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        linePaint,
      );
    }
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.18);
    for (var i = 0; i < 18; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        1.2,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CaptchaNoisePainter oldDelegate) =>
      oldDelegate.seed != seed;
}
