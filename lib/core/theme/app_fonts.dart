import 'package:flutter/material.dart';

/// Projeye gömülü fontlar için yardımcı sınıf.
///
/// Google Fonts paketinin internet/dosya sistemi bağımlılığını tamamen ortadan
/// kaldırır. Fontlar [assets/fonts/] klasörüne gömülüdür ve pubspec.yaml'da
/// tanımlıdır. Türkçe karakter tam desteği sağlar (İ, ğ, ş, ç, ö, ü).
///
/// Kullanım:
///   AppFonts.nunito(fontSize: 16, fontWeight: FontWeight.bold)
///   AppFonts.barlowCondensed(fontSize: 24, color: Colors.white)
class AppFonts {
  AppFonts._();

  // ─── Font Aile İsimleri (pubspec.yaml ile eşleşmeli) ──────────────────────
  static const String _nunito = 'Nunito';
  static const String _barlowCondensed = 'BarlowCondensed';

  // ─── Nunito (Body / UI Fontu) ─────────────────────────────────────────────

  /// Nunito font stili döndürür.
  /// Türkçe tam destek: İ, Ğ, Ş, Ç, Ö, Ü ve tüm küçük harfler.
  static TextStyle nunito({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) {
    return (textStyle ?? const TextStyle()).copyWith(
      fontFamily: _nunito,
      color: color,
      backgroundColor: backgroundColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      textBaseline: textBaseline,
      height: height,
      locale: locale,
      foreground: foreground,
      background: background,
      shadows: shadows,
      fontFeatures: fontFeatures,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
    );
  }

  /// Nunito ile tam bir [TextTheme] oluşturur.
  static TextTheme nunitoTextTheme([TextTheme? textTheme]) {
    final base = textTheme ?? ThemeData().textTheme;
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontFamily: _nunito),
      displayMedium: base.displayMedium?.copyWith(fontFamily: _nunito),
      displaySmall: base.displaySmall?.copyWith(fontFamily: _nunito),
      headlineLarge: base.headlineLarge?.copyWith(fontFamily: _nunito),
      headlineMedium: base.headlineMedium?.copyWith(fontFamily: _nunito),
      headlineSmall: base.headlineSmall?.copyWith(fontFamily: _nunito),
      titleLarge: base.titleLarge?.copyWith(fontFamily: _nunito),
      titleMedium: base.titleMedium?.copyWith(fontFamily: _nunito),
      titleSmall: base.titleSmall?.copyWith(fontFamily: _nunito),
      bodyLarge: base.bodyLarge?.copyWith(fontFamily: _nunito),
      bodyMedium: base.bodyMedium?.copyWith(fontFamily: _nunito),
      bodySmall: base.bodySmall?.copyWith(fontFamily: _nunito),
      labelLarge: base.labelLarge?.copyWith(fontFamily: _nunito),
      labelMedium: base.labelMedium?.copyWith(fontFamily: _nunito),
      labelSmall: base.labelSmall?.copyWith(fontFamily: _nunito),
    );
  }

  // ─── Barlow Condensed (Başlık / Display Fontu) ────────────────────────────

  /// Barlow Condensed font stili döndürür.
  /// Bebas Neue'ye benzer atletik/bold görünüm, Türkçe tam destek.
  static TextStyle barlowCondensed({
    TextStyle? textStyle,
    Color? color,
    Color? backgroundColor,
    double? fontSize,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? wordSpacing,
    TextBaseline? textBaseline,
    double? height,
    Locale? locale,
    Paint? foreground,
    Paint? background,
    List<Shadow>? shadows,
    List<FontFeature>? fontFeatures,
    TextDecoration? decoration,
    Color? decorationColor,
    TextDecorationStyle? decorationStyle,
    double? decorationThickness,
  }) {
    return (textStyle ?? const TextStyle()).copyWith(
      fontFamily: _barlowCondensed,
      color: color,
      backgroundColor: backgroundColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
      wordSpacing: wordSpacing,
      textBaseline: textBaseline,
      height: height,
      locale: locale,
      foreground: foreground,
      background: background,
      shadows: shadows,
      fontFeatures: fontFeatures,
      decoration: decoration,
      decorationColor: decorationColor,
      decorationStyle: decorationStyle,
      decorationThickness: decorationThickness,
    );
  }
}
