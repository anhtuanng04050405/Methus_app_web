import 'dart:async';

import 'package:demo_app/config/supabase_config.dart';
import 'package:demo_app/l10n/vi_supabase_auth_localizations.dart';
import 'package:demo_app/pages/auth_page.dart';
import 'package:demo_app/pages/home_page.dart';
import 'package:demo_app/pages/update_password_page.dart';
import 'package:demo_app/screen/auth_error_screen.dart';
import 'package:demo_app/screen/landing_screen.dart';
import 'package:demo_app/widgets/mobile_web_simulator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_auth_ui/supabase_auth_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    publishableKey: SupabaseConfig.supabasePublishableKey,
  );

  runApp(const DemoApp());
}

class DemoApp extends StatefulWidget {
  const DemoApp({
    super.key,
    this.initialRouteOverride,
    this.enableWebMobileFrame,
    this.enableSimulatorLiveClock = true,
  });

  /// Tùy chọn ghi đè route khởi đầu (hữu ích cho kiểm thử hoặc deep link).
  final String? initialRouteOverride;

  /// Bật/tắt khung mô phỏng điện thoại trên web (mặc định tự động bật khi [kIsWeb]).
  final bool? enableWebMobileFrame;

  /// Bật đồng hồ cập nhật định kỳ trên thanh trạng thái mô phỏng.
  final bool enableSimulatorLiveClock;

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<AuthState> _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        unawaited(_navigatorKey.currentState?.pushNamed('/update-password'));
      }
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasSession = Supabase.instance.client.auth.currentSession != null;
    final initialRoute =
        widget.initialRouteOverride ?? (hasSession ? '/home' : '/');

    final useMobileWebSimulator = widget.enableWebMobileFrame ?? kIsWeb;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Methus - Ôn đúng chỗ hổng',
      locale: const Locale('vi'),
      localizationsDelegates:
          ViSupabaseAuthLocalizations.localizationsDelegates,
      supportedLocales: ViSupabaseAuthLocalizations.supportedLocales,
      scrollBehavior: useMobileWebSimulator
          ? const MobileWebScrollBehavior()
          : null,
      theme: ThemeData(
        useMaterial3: true,
        platform: useMobileWebSimulator ? TargetPlatform.iOS : null,
        visualDensity: useMobileWebSimulator
            ? VisualDensity.standard
            : VisualDensity.adaptivePlatformDensity,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E88E5)),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      builder: (context, child) => MobileWebSimulator(
        navigatorKey: _navigatorKey,
        enabled: useMobileWebSimulator,
        enableLiveClock: widget.enableSimulatorLiveClock,
        child: child ?? const SizedBox.shrink(),
      ),
      initialRoute: initialRoute,
      routes: {
        '/': (context) => const LandingScreen(),
        '/dang-nhap': (context) => const AuthPage(),
        '/auth': (context) => const AuthPage(),
        '/home': (context) => const HomePage(),
        '/sv': (context) => const HomePage(requiredRole: 'student'),
        '/gv': (context) => const HomePage(requiredRole: 'lecturer'),
        '/loi-xac-thuc': (context) => const AuthErrorScreen(),
        '/update-password': (context) => const UpdatePasswordPage(),
      },
    );
  }
}
