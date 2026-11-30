import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_theme.dart';

const _dotCyclesPerSway = 3;

class RegistrationCaptcha extends StatefulWidget {
  const RegistrationCaptcha({super.key});

  @override
  RegistrationCaptchaState createState() => RegistrationCaptchaState();
}

class RegistrationCaptchaState extends State<RegistrationCaptcha>
    with SingleTickerProviderStateMixin {
  final _answerController = TextEditingController();
  final _random = Random.secure();
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800 * _dotCyclesPerSway),
  );
  late String _code = _generateCode();
  late final _numberMask = TextPainter(
    text: _maskText(_code),
    textDirection: TextDirection.ltr,
  )..layout();
  String? _errorText;

  String _generateCode() => (10000 + _random.nextInt(90000)).toString();

  TextSpan _maskText(String code) => TextSpan(
        text: code,
        style: TextStyle(
          fontSize: 58,
          fontWeight: FontWeight.w900,
          letterSpacing: 4,
          foreground: Paint()..blendMode = BlendMode.dstOut,
        ),
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  bool verify() {
    final answer = _answerController.text;
    if (answer == _code) return true;

    if (answer.isEmpty) {
      setState(() => _errorText = 'Masukkan angka pada gambar.');
    } else {
      _refresh(errorText: 'CAPTCHA salah. Masukkan angka pada gambar baru.');
    }
    return false;
  }

  void _refresh({String? errorText}) {
    String newCode;
    do {
      newCode = _generateCode();
    } while (newCode == _code);

    _answerController.clear();
    setState(() {
      _code = newCode;
      _numberMask
        ..text = _maskText(newCode)
        ..layout();
      _errorText = errorText;
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    _numberMask.dispose();
    _answerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          still
              ? 'Baca 5 angka dari titik yang lebih gelap.'
              : 'Baca 5 angka dari titik yang bergerak ke atas.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Semantics(
                image: true,
                label: 'Gambar CAPTCHA berisi lima angka',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: RepaintBoundary(
                      child: SizedBox(
                        height: 80,
                        child: CustomPaint(
                          painter: _CaptchaPainter(_code, _numberMask, _motion,
                              still: still),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Ganti gambar CAPTCHA',
              onPressed: () => _refresh(),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _answerController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          decoration: InputDecoration(
            labelText: 'Masukkan 5 angka CAPTCHA',
            errorText: _errorText,
            errorMaxLines: 2,
          ),
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
        ),
      ],
    );
  }
}

class _CaptchaPainter extends CustomPainter {
  _CaptchaPainter(this.code, this.mask, this.motion, {required this.still})
      : super(repaint: motion);

  final String code;
  final TextPainter mask;
  final Animation<double> motion;
  final bool still;
  static const _tileHeight = 84.0;
  static const _spacing = 3.0;
  double? _textureWidth;
  late Float32List _dots;
  final _ink = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.65;

  // Reuse one seamless tile so moving dots keep their identity between frames.
  void _prepareDots(double width) {
    if (_textureWidth == width) return;
    _textureWidth = width;
    final random = Random(int.parse(code));
    final cols = (width / _spacing).ceil();
    final rows = (_tileHeight / _spacing).round();
    _dots = Float32List(cols * rows * 2);
    var i = 0;
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        _dots[i++] = (col + random.nextDouble()) * _spacing;
        _dots[i++] = (row + random.nextDouble()) * _spacing;
      }
    }
  }

  void _drawField(Canvas canvas, Size size, double phase, Color color) {
    _ink.color = color;
    final offset = (phase % 1) * _tileHeight;
    for (var y = offset - _tileHeight; y < size.height + 1; y += _tileHeight) {
      canvas.save();
      canvas.translate(0, y);
      canvas.drawRawPoints(ui.PointMode.points, _dots, _ink);
      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _prepareDots(size.width);
    final bounds = Offset.zero & size;
    final dotPhase = motion.value * _dotCyclesPerSway;

    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(
      bounds,
      const Radius.circular(AppRadius.md),
    ));

    _drawField(canvas, size, 0.37 - dotPhase, AppColors.textPrimary);

    // Cut the digits out of the downward-moving layer to reveal the upward one.
    canvas.saveLayer(bounds, Paint());
    canvas.drawColor(AppColors.surfaceElevated, BlendMode.src);
    _drawField(canvas, size, dotPhase,
        still ? AppColors.borderSubtle : AppColors.textPrimary);
    final scale = min(
        1.0, min(size.width * 0.92 / mask.width, size.height / mask.height));
    final angle = 2 * pi * motion.value;
    final swayX = still ? 0.0 : 4 * sin(angle);
    final swayY = still ? 0.0 : 1.5 * cos(angle);
    canvas.translate(size.width / 2 + swayX, size.height / 2 + swayY);
    canvas.scale(scale);
    mask.paint(canvas, Offset(-mask.width / 2, -mask.height / 2));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CaptchaPainter oldDelegate) =>
      oldDelegate.code != code ||
      oldDelegate.still != still ||
      oldDelegate.motion != motion;
}
