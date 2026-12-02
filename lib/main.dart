import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_manager.dart';
import 'core/utils/app_logger.dart';
import 'features/splash/splash_screen.dart';
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.info('APP', 'Uygulama başlatılıyor...');

  // ──────────────────────────────────────────────
  // GLOBAL HATA YAKALAYICIlar — tam hata mesajı ve stack trace basar
  // ──────────────────────────────────────────────

  // 1) Flutter framework hataları (widget build, layout, assertion vs.)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('==========================================');
    debugPrint('[ERROR] FLUTTER HATASI: ${details.exceptionAsString()}');
    debugPrint('[KONUM] ${details.context}');
    debugPrint('[STACK TRACE]\n${details.stack}');
    debugPrint('==========================================');
  };

  // 2) Dart async hataları (Future, Stream, platform channel assertion vs.)
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('==========================================');
    debugPrint('[ERROR] DART/PLATFORM HATASI: $error');
    debugPrint('[STACK TRACE]\n$stack');
    debugPrint('==========================================');
    return true; // true -> crash'i engelle, devam et
  };

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );
  AppLogger.success('APP', 'Supabase bağlantısı hazır');

  // Bildirim servisi ve tema yöneticisini paralel başlat
  await Future.wait([
    NotificationService().init(),
    ThemeManager.instance.init(),
  ]);
  AppLogger.success('APP', 'Bildirim servisi hazır');
  AppLogger.success('APP', 'Tema yöneticisi hazır');

  // Set status bar and navigation bar styles initially
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const AstraLiftApp());
}


class AstraLiftApp extends StatelessWidget {
  const AstraLiftApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeManager.instance,
      builder: (context, child) {
        return MaterialApp(
          title: 'AstraLift',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.acikTema,
          darkTheme: AppTheme.karanlikTema,
          themeMode: ThemeManager.instance.themeMode,
          // Türkçe dil desteği — sistem widget'ları (DatePicker, AlertDialog vb.) Türkçe olur
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('tr', 'TR'), // Türkçe (birincil)
            Locale('en', 'US'), // İngilizce (yedek)
          ],
          locale: const Locale('tr', 'TR'),
          home: const AcilisEkrani(),
        );
      },
    );
  }
}
