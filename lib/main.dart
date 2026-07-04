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

  // iOS 26 + Flutter 3.44 uyumluluk düzeltmesi:
  // iOS, TextField'a dokunulduğunda flutter/platform kanalına
  // ContextMenu.onDismissSystemContextMenu ve ContextMenu.onPerformCustomAction
  // mesajları gönderiyor. Flutter'ın ServicesBinding._handlePlatformMessage'ı
  // SystemContextMenuClient kayıtlı olmadığında assert(false) ile crash oluyor.
  // Bu interceptor söz konusu mesajları sessizce tüketir.
  _iosContextMenuFix();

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

/// iOS 26 + Flutter 3.44 context menu crash düzeltmesi.
///
/// iOS 26, metin alanlarına dokunulduğunda `flutter/platform` kanalı üzerinden
/// `ContextMenu.onDismissSystemContextMenu` ve `ContextMenu.onPerformCustomAction`
/// mesajları gönderiyor. Flutter'ın `ServicesBinding._handlePlatformMessage`'ı
/// `SystemContextMenuClient` kayıtlı olmadığında `assert(false)` ile crash veriyor.
/// Bu fonksiyon söz konusu mesajları sessizce tüketir; gerçek mesajlar yine
/// `defaultBinaryMessenger` üzerinden iletilir.
void _iosContextMenuFix() {
  const channel = MethodChannel('flutter/platform');
  channel.setMethodCallHandler((MethodCall call) async {
    // iOS 26'nın gönderdiği sistem context menu mesajlarını yakala ve yoksay.
    if (call.method == 'ContextMenu.onDismissSystemContextMenu' ||
        call.method == 'ContextMenu.onPerformCustomAction') {
      AppLogger.warn('APP', 'iOS context menu mesajı yakalandı: ${call.method}');
      return null;
    }
    // Diğer tüm flutter/platform mesajlarını Flutter'ın kendi handler'ına ilet.
    // Bilinmeyen method → MissingPluginException fırlatarak varsayılan
    // ServicesBinding'in devralmasına izin ver.
    throw MissingPluginException('${call.method} not handled by custom interceptor');
  });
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
