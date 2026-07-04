import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';

/// AstraLift uygulama teması ve renk paletleri.
class AppTheme {
  AppTheme._();

  // ==========================================
  // 🖤 KOYU TEMA (DARK MODE) RENKLERİ
  // ==========================================
  static const Color koyuArka = Color(0xFF0C0C0E); // Sleek Obsidian Black
  static const Color koyuKart = Color(0xFF17171C); // Premium Slate Charcoal
  static const Color koyuVurgu = Color(0xFFF43F5E); // Warm Crimson Rose
  static const Color koyuAktif = Color(0xFF38BDF8); // Steel Sky Blue
  static const Color koyuYazi = Color(0xFFF4F4F5); // Crisp Zinc Off-white

  // ==========================================
  // 🤍 AÇIK TEMA (LIGHT MODE) RENKLERİ
  // ==========================================
  static const Color acikArka = Color(0xFFF8FAFC); // Soft Premium Slate White
  static const Color acikKart = Color(0xFFFFFFFF); // Pure White
  static const Color acikVurgu = Color(0xFFE11D48); // High Contrast Crimson
  static const Color acikAktif = Color(0xFF0284C7); // High Contrast Cobalt Blue
  static const Color acikYazi = Color(0xFF0F172A); // Deep Slate Gray-Black

  // --- Legacy / Geriye Dönük Uyumluluk İçin Eski Renkler ---
  static const Color siyahArka = Color(0xFF000000);
  static const Color neonMavi = Color(0xFF42A5F5);
  static const Color gumus = Color(0xFFC0C0C0);
  static const Color acikGumus = Color(0xFFE8E8E8);
  static const Color sloganGri = Color(0xFF90A4AE);
  static const Color neonMor = Color(0xFFAB47BC);
  static const Color koyuMor = Color(0xFF7B1FA2);
  static const Color griArka = Color(0xFF111111);
  static const Color koyuMaviKart = Color(0xFF0D0D1A);

  // ==========================================
  // KOYU TEMA TANIMLAMASI
  // ==========================================
  static ThemeData get karanlikTema {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: koyuArka,
      cardColor: koyuKart,
      dividerColor: koyuYazi.withValues(alpha: 0.1),
      dialogTheme: const DialogThemeData(
        backgroundColor: koyuKart,
      ),
      colorScheme: const ColorScheme.dark(
        primary: koyuVurgu,
        secondary: koyuAktif,
        surface: koyuKart,
        onSurface: koyuYazi,
        onPrimary: koyuArka,
      ),
      // iOS 26 sistem context menüsü crash'ini önlemek için Flutter kendi
      // kopyala/yapıştır menüsünü kullanır (SystemContextMenu devre dışı)
      textSelectionTheme: const TextSelectionThemeData(
        selectionColor: Color(0x4038BDF8),
        selectionHandleColor: koyuAktif,
      ),
      // Default font theme
      textTheme: AppFonts.nunitoTextTheme(ThemeData.dark().textTheme).copyWith(
        bodyLarge: const TextStyle(color: koyuYazi),
        bodyMedium: TextStyle(color: koyuYazi.withValues(alpha: 0.7)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: koyuYazi),
      ),
    );
  }

  // ==========================================
  // AÇIK TEMA TANIMLAMASI
  // ==========================================
  static ThemeData get acikTema {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: acikArka,
      cardColor: acikKart,
      dividerColor: acikYazi.withValues(alpha: 0.1),
      dialogTheme: const DialogThemeData(
        backgroundColor: acikKart,
      ),
      colorScheme: const ColorScheme.light(
        primary: acikVurgu,
        secondary: acikAktif,
        surface: acikKart,
        onSurface: acikYazi,
        onPrimary: Colors.white,
      ),
      // iOS 26 sistem context menüsü crash'ini önlemek için Flutter kendi
      // kopyala/yapıştır menüsünü kullanır (SystemContextMenu devre dışı)
      textSelectionTheme: const TextSelectionThemeData(
        selectionColor: Color(0x400284C7),
        selectionHandleColor: acikAktif,
      ),
      // Default font theme
      textTheme: AppFonts.nunitoTextTheme(ThemeData.light().textTheme).copyWith(
        bodyLarge: const TextStyle(color: acikYazi),
        bodyMedium: TextStyle(color: acikYazi.withValues(alpha: 0.7)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: acikYazi),
      ),
    );
  }
}

/// Dynamic access helper extension for theme variables from context.
extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  bool get isDarkMode => theme.brightness == Brightness.dark;

  // Primary Theme Colors (Adapts to Light/Dark)
  Color get scaffoldBackgroundColor => theme.scaffoldBackgroundColor;
  Color get cardColor => theme.cardColor;
  Color get primaryColor => theme.colorScheme.primary; // Neon Limon Yeşili / Siber Turuncu
  Color get secondaryColor => theme.colorScheme.secondary; // Elektrik Mavisi / Dijital Mavi
  Color get textColor => theme.colorScheme.onSurface; // Beyaz / Lacivert Füme
  Color get dividerColor => theme.dividerColor;
  Color get onPrimaryColor => theme.colorScheme.onPrimary;

  // Custom transparent/opacity variations of text color
  // Dynamically adjusted to preserve high readability/contrast in light mode
  Color get textColor70 => textColor.withValues(alpha: isDarkMode ? 0.7 : 0.85);
  Color get textColor60 => textColor.withValues(alpha: isDarkMode ? 0.6 : 0.78);
  Color get textColor54 => textColor.withValues(alpha: isDarkMode ? 0.54 : 0.72);
  Color get textColor38 => textColor.withValues(alpha: isDarkMode ? 0.38 : 0.58);
  Color get textColor30 => textColor.withValues(alpha: isDarkMode ? 0.3 : 0.48);
  Color get textColor24 => textColor.withValues(alpha: isDarkMode ? 0.24 : 0.38);
  Color get textColor12 => textColor.withValues(alpha: isDarkMode ? 0.12 : 0.22);
  Color get textColor10 => textColor.withValues(alpha: isDarkMode ? 0.1 : 0.18);
  Color get textColor05 => textColor.withValues(alpha: isDarkMode ? 0.05 : 0.08);
}
