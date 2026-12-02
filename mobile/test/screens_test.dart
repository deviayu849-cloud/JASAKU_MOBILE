import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyek2/config/app_theme.dart';
import 'package:proyek2/screens/login_screen.dart';
import 'package:proyek2/screens/register_screen.dart';
import 'package:proyek2/screens/register_technician_screen.dart';
import 'package:proyek2/widgets/registration_captcha.dart';

void main() {
  group('Authentication Screens UI Tests', () {
    testWidgets('LoginScreen renders brand header, inputs, and action buttons',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      );

      // Verify brand header
      expect(find.text('JASAKU'), findsOneWidget);
      expect(find.text('Masuk ke Akun Anda'), findsOneWidget);

      // Verify input fields
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);

      // Verify buttons
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);
      expect(find.text('Daftar Customer'), findsOneWidget);
      expect(find.text('Daftar Teknisi'), findsOneWidget);
    });

    testWidgets(
        'RegisterScreen renders customer registration form with validation',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      );

      expect(find.text('Daftar Customer'), findsOneWidget);
      expect(find.text('Informasi Akun'), findsOneWidget);
      expect(find.text('Keamanan'), findsOneWidget);
      expect(find.text('Daftar Akun Customer'), findsOneWidget);

      // Ensure button is visible in scrollable view and tap submit with empty fields
      final submitButton = find.text('Daftar Akun Customer');
      await tester.ensureVisible(submitButton);
      await tester.pump();
      await tester.tap(submitButton);
      await tester.pump();

      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
    });

    testWidgets('RegisterTechnicianScreen renders technician registration form',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterTechnicianScreen(),
        ),
      );

      expect(find.text('Daftar Mitra Teknisi'), findsWidgets);
      expect(find.text('Informasi Profil Mitra'), findsOneWidget);
      expect(find.text('Keamanan Akun'), findsOneWidget);

      // Ensure submit button is visible and tap with empty fields
      final submitButton = find.byType(FilledButton);
      await tester.ensureVisible(submitButton);
      await tester.pump();
      await tester.tap(submitButton);
      await tester.pump();

      // Scroll back up to verify validation messages
      await tester.scrollUntilVisible(
        find.text('Nama lengkap wajib diisi.'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
    });

    testWidgets('CAPTCHA animates unless the device requests reduced motion',
        (tester) async {
      Widget captcha({required bool reducedMotion}) => MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reducedMotion),
              child: const Scaffold(body: RegistrationCaptcha()),
            ),
          );
      final picture = find.descendant(
        of: find.bySemanticsLabel('Gambar CAPTCHA berisi lima angka'),
        matching: find.byType(CustomPaint),
      );
      await tester.pumpWidget(captcha(reducedMotion: false));
      final painter = tester.widget<CustomPaint>(picture).painter!;
      var ticks = 0;
      void countTick() => ticks++;
      painter.addListener(countTick);
      addTearDown(() => painter.removeListener(countTick));
      await tester.pump(const Duration(milliseconds: 64));
      expect(ticks, greaterThan(0));

      await tester.pumpWidget(captcha(reducedMotion: true));
      expect(find.text('Baca 5 angka dari titik yang lebih gelap.'),
          findsOneWidget);
      final pausedTicks = ticks;
      await tester.pump(const Duration(milliseconds: 64));
      expect(ticks, pausedTicks);

      await tester.pumpWidget(captcha(reducedMotion: false));
      expect(find.text('Baca 5 angka dari titik yang bergerak ke atas.'),
          findsOneWidget);
      await tester.pump(const Duration(milliseconds: 64));
      expect(ticks, greaterThan(pausedTicks));
    });

    for (final technician in [false, true]) {
      final role = technician ? 'Technician' : 'Customer';
      testWidgets('$role keeps form data after a failed CAPTCHA',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 780);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: technician
                ? const RegisterTechnicianScreen()
                : const RegisterScreen(),
          ),
        );

        final fields = <String, String>{
          'Nama Lengkap': 'Pengguna Demo',
          'Email': 'demo@example.com',
          if (technician) 'Nomor Telepon / WhatsApp': '081234567890',
          if (!technician) 'Nomor Telepon': '081234567890',
          if (technician) 'Spesialisasi / Keahlian': 'Servis AC',
          if (technician) 'Alamat Domisili Operasional': 'Jalan Melati 8',
          if (!technician) 'Alamat Lengkap': 'Jalan Melati 8',
          'Password': 'contoh-sandi-123',
          'Konfirmasi Password': 'contoh-sandi-123',
        };

        for (final entry in fields.entries) {
          final field = find.widgetWithText(TextFormField, entry.key);
          await tester.ensureVisible(field);
          await tester.enterText(field, entry.value);
        }

        final captcha = find.byType(RegistrationCaptcha);
        final image = find
            .descendant(
              of: captcha,
              matching: find.byType(CustomPaint),
            )
            .first;
        final answer =
            find.widgetWithText(TextField, 'Masukkan 5 angka CAPTCHA');
        final submit = find.widgetWithText(
          FilledButton,
          technician ? 'Daftar Mitra Teknisi' : 'Daftar Akun Customer',
        );
        final initialImage = tester.widget<CustomPaint>(image).painter!;
        final confirmation = find.widgetWithText(
          TextFormField,
          'Konfirmasi Password',
        );
        expect(
          tester.getTopLeft(captcha).dy,
          greaterThan(tester.getBottomLeft(confirmation).dy),
        );
        expect(
          tester.getBottomLeft(captcha).dy,
          lessThan(tester.getTopLeft(submit).dy),
        );

        Future<void> tapSubmit() async {
          // Let the focused field finish scrolling before moving to the button.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.ensureVisible(submit);
          await tester.pump();
          await tester.tap(submit);
          await tester.pump();
        }

        await tapSubmit();
        expect(find.text('Masukkan angka pada gambar.'), findsOneWidget);
        expect(
          tester
              .widget<CustomPaint>(image)
              .painter!
              .shouldRepaint(initialImage),
          isFalse,
        );

        await tester.ensureVisible(answer);
        await tester.enterText(answer, '00000');
        await tapSubmit();

        expect(
          find.text('CAPTCHA salah. Masukkan angka pada gambar baru.'),
          findsOneWidget,
        );
        expect(
          tester
              .widget<CustomPaint>(image)
              .painter!
              .shouldRepaint(initialImage),
          isTrue,
        );
        expect(tester.widget<TextField>(answer).controller!.text, isEmpty);
        for (final entry in fields.entries) {
          final field = find.widgetWithText(TextFormField, entry.key);
          final input = find.descendant(
            of: field,
            matching: find.byType(EditableText),
          );
          expect(
              tester.widget<EditableText>(input).controller.text, entry.value);
        }
      });
    }
  });
}
