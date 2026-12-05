
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'config/app_theme.dart';
import 'firebase_options.dart';
import 'models/user.dart';
import 'screens/admin_dashboard.dart';
import 'screens/customer_dashboard.dart';
import 'screens/technician_dashboard.dart';
import 'screens/welcome_screen.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Daftarkan handler untuk pesan background.
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  // Inisialisasi layanan notifikasi & tema Web-matched.
  await NotificationService.initialize();
  await ThemeController.load();

  runApp(const MyApp());
}


class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Future<Widget> _initialScreenFuture;

  @override
  void initState() {
    super.initState();

    _initialScreenFuture = _initialScreen();
  }

  Future<Widget> _initialScreen() async {
    try {
      debugPrint('Memeriksa token login...');

      final token = await ApiService.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('Token tidak ditemukan. Membuka WelcomeScreen.');
        return const WelcomeScreen();
      }

      debugPrint('Token ditemukan. Mengambil profil...');

      final User user = await ApiService.getProfile();

      debugPrint('========== USER PROFILE ==========');
      debugPrint('ID: ${user.id}');
      debugPrint('Nama: ${user.name}');
      debugPrint('Email: ${user.email}');
      debugPrint('Role: ${user.role}');
      debugPrint('Is Customer: ${user.isCustomer}');
      debugPrint('Is Technician: ${user.isTechnician}');
      debugPrint('Is Admin: ${user.isAdmin}');
      debugPrint('==================================');

      if (user.isAdmin) {
        await ApiService.clearSession();
        return const WelcomeScreen();
      }

      return _dashboardFor(user);
    } catch (e, stackTrace) {
      debugPrint('ERROR INITIAL SCREEN: $e');
      debugPrint('$stackTrace');

      await ApiService.clearSession();

      return const WelcomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'JASAKU',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: FutureBuilder<Widget>(
            future: _initialScreenFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Scaffold(
                  backgroundColor: themeMode == ThemeMode.dark
                      ? AppColors.darkBackground
                      : AppColors.background,
                  body: const Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return const WelcomeScreen();
              }

              return snapshot.data ?? const WelcomeScreen();
            },
          ),
        );
      },
    );
  }

  Widget _dashboardFor(User user) {
    if (user.isAdmin) {
      return AdminDashboard(initialUser: user);
    }

    if (user.isTechnician) {
      return TechnicianDashboard(initialUser: user);
    }

    return CustomerDashboard(initialUser: user);
  }
}
