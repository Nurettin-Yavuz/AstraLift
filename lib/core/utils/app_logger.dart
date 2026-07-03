import 'package:flutter/foundation.dart';

/// Uygulama genelinde konsol logları için merkezi yardımcı sınıf.
/// Yalnızca debug modda (`kDebugMode`) çıktı üretir.
class AppLogger {
  AppLogger._();

  static const String _prefix = '🏋️ AstraLift';

  static void _log(String level, String tag, String message) {
    if (!kDebugMode) return;
    final time = DateTime.now().toIso8601String().substring(11, 19);
    debugPrint('[$time] $_prefix [$level] [$tag] $message');
  }

  /// Genel bilgi mesajı
  static void info(String tag, String message) => _log('INFO', tag, message);

  /// Kullanıcı aksiyonu (buton, form gönderimi vb.)
  static void action(String tag, String message) => _log('ACTION', tag, message);

  /// Ekran yaşam döngüsü (açıldı / kapandı)
  static void screen(String tag, String message) => _log('SCREEN', tag, message);

  /// Sayfa geçişleri
  static void nav(String tag, String message) => _log('NAV', tag, message);

  /// Uyarı (kritik olmayan sorunlar)
  static void warn(String tag, String message, [Object? error]) {
    final detail = error != null ? ' → $error' : '';
    _log('WARN', tag, '$message$detail');
  }

  /// Hata
  static void error(String tag, String message, [Object? error, StackTrace? stack]) {
    final detail = error != null ? ' → $error' : '';
    _log('ERROR', tag, '$message$detail');
    if (stack != null && kDebugMode) {
      debugPrint(stack.toString());
    }
  }

  /// Veritabanı / API işlemi başarılı
  static void success(String tag, String message) => _log('OK', tag, message);
}
