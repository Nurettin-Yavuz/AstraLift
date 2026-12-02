import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_tokens.dart';

/// AstraLift uygulama temasi ve renk paletleri.
///
/// 60-30-10 renk oranina gore (arka plan / yuzey / imza vurgu)
/// koyu ve acik tema tanimlamalarini saglar.
class AppTheme {
  AppTheme._();

  // ==========================================
  // KOYU TEMA (DARK MODE) RENKLERI
  // ==========================================
  static const Color koyuArka = AppColors.darkBackground;
  static const Color koyuKart = AppColors.darkSurface;
  static const Color koyuVurgu = AppColors.darkPrimary;
  static const Color koyuAktif = AppColors.darkSecondary;
  static const Color koyuYazi = AppColors.darkText;

  // ==========================================
  // ACIK TEMA (LIGHT MODE) RENKLERI
  // ==========================================
  static const Color acikArka = AppColors.lightBackground;
  static const Color acikKart = AppColors.lightSurface;
  static const Color acikVurgu = AppColors.lightPrimary;
  static const Color acikAktif = AppColors.lightSecondary;
  static const Color acikYazi = AppColors.lightText;

  // ==========================================
  // KOYU TEMA TANIMLAMASI
  // ==========================================
  static ThemeData get karanlikTema {
    return _buildTheme(
      brightness: Brightness.dark,
      background: koyuArka,
      surface: koyuKart,
      elevatedSurface: AppColors.darkSurfaceElevated,
      primary: koyuVurgu,
      onPrimary: koyuArka,
      secondary: koyuAktif,
      text: koyuYazi,
      mutedText: AppColors.darkMutedText,
      border: AppColors.darkBorder,
      divider: AppColors.darkDivider,
      danger: AppColors.darkDanger,
      selectionColor: const Color(0x4038BDF8),
    );
  }

  // ==========================================
  // ACIK TEMA TANIMLAMASI
  // ==========================================
  static ThemeData get acikTema {
    return _buildTheme(
      brightness: Brightness.light,
      background: acikArka,
      surface: acikKart,
      elevatedSurface: AppColors.lightSurfaceElevated,
      primary: acikVurgu,
      onPrimary: Colors.white,
      secondary: acikAktif,
      text: acikYazi,
      mutedText: AppColors.lightMutedText,
      border: AppColors.lightBorder,
      divider: AppColors.lightDivider,
      danger: AppColors.lightDanger,
      selectionColor: const Color(0x400284C7),
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color elevatedSurface,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color text,
    required Color mutedText,
    required Color border,
    required Color divider,
    required Color danger,
    required Color selectionColor,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final ThemeData baseTheme =
        isDark ? ThemeData.dark() : ThemeData.light();

    final ColorScheme colorScheme = isDark
        ? ColorScheme.dark(
            primary: primary,
            onPrimary: onPrimary,
            secondary: secondary,
            onSecondary: background,
            surface: surface,
            onSurface: text,
            surfaceContainerHighest: elevatedSurface,
            error: danger,
            onError: Colors.white,
            outline: border,
            outlineVariant: divider,
          )
        : ColorScheme.light(
            primary: primary,
            onPrimary: onPrimary,
            secondary: secondary,
            onSecondary: Colors.white,
            surface: surface,
            onSurface: text,
            surfaceContainerHighest: elevatedSurface,
            error: danger,
            onError: Colors.white,
            outline: border,
            outlineVariant: divider,
          );

    OutlineInputBorder inputBorder(Color color, {double width = 1.0}) {
      return OutlineInputBorder(
        borderRadius: AppRadius.mdBorder,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: divider,
      colorScheme: colorScheme,
      // iOS 26 sistem context menusu crash'ini onlemek icin Flutter kendi
      // kopyala/yapistir menusunu kullanir
      textSelectionTheme: TextSelectionThemeData(
        selectionColor: selectionColor,
        selectionHandleColor: secondary,
      ),
      textTheme: AppFonts.nunitoTextTheme(baseTheme.textTheme).copyWith(
        bodyLarge: AppFonts.nunito(color: text),
        bodyMedium: AppFonts.nunito(color: text.withValues(alpha: 0.72)),
        bodySmall: AppFonts.nunito(color: mutedText),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        iconTheme: IconThemeData(color: text),
        titleTextStyle: AppFonts.nunito(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgBorder,
          side: BorderSide(
            color: border,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.xlBorder,
          side: BorderSide(
            color: border,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 16,
        ),
        labelStyle: AppFonts.nunito(
          color: mutedText,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: AppFonts.nunito(
          color: secondary,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: AppFonts.nunito(
          color: mutedText.withValues(alpha: 0.7),
          fontSize: 14,
        ),
        errorStyle: AppFonts.nunito(
          color: danger,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        disabledBorder: inputBorder(border.withValues(alpha: 0.5)),
        focusedBorder: inputBorder(secondary, width: 1.5),
        errorBorder: inputBorder(danger),
        focusedErrorBorder: inputBorder(danger, width: 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          disabledBackgroundColor: primary.withValues(alpha: 0.35),
          disabledForegroundColor: onPrimary.withValues(alpha: 0.6),
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorder,
          ),
          textStyle: AppFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          backgroundColor: Colors.transparent,
          elevation: 0,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.md,
          ),
          side: BorderSide(
            color: border,
            width: AppColors.hairlineBorderWidth,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.mdBorder,
          ),
          textStyle: AppFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: mutedText.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
          side: BorderSide(
            color: border,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: elevatedSurface,
        elevation: 0,
        contentTextStyle: AppFonts.nunito(
          color: text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdBorder,
          side: BorderSide(
            color: border,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          final bool selected = states.contains(WidgetState.selected);
          return AppFonts.nunito(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? text : mutedText,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? primary : mutedText,
          );
        }),
      ),
    );
  }
}

/// Tema degiskenlerine [BuildContext] uzerinden hizli erisim uzantisi.
extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  bool get isDarkMode => theme.brightness == Brightness.dark;

  // Ana Tema Renkleri (Acik/Koyu Mod Uyumlu)
  Color get scaffoldBackgroundColor => theme.scaffoldBackgroundColor;
  Color get cardColor => theme.cardColor;
  Color get primaryColor => theme.colorScheme.primary;
  Color get secondaryColor => theme.colorScheme.secondary;
  Color get textColor => theme.colorScheme.onSurface;
  Color get dividerColor => theme.dividerColor;
  Color get onPrimaryColor => theme.colorScheme.onPrimary;

  // Tasarim Sistemi Yuzey, Kenarlik ve Semantik Renk Yardimcilari
  Color get surfaceBorderColor =>
      isDarkMode ? AppColors.darkBorder : AppColors.lightBorder;
  Color get surfaceElevatedColor =>
      isDarkMode ? AppColors.darkSurfaceElevated : AppColors.lightSurfaceElevated;
  Color get mutedTextColor =>
      isDarkMode ? AppColors.darkMutedText : AppColors.lightMutedText;
  Color get successColor =>
      isDarkMode ? AppColors.darkSuccess : AppColors.lightSuccess;
  Color get warningColor =>
      isDarkMode ? AppColors.darkWarning : AppColors.lightWarning;
  Color get dangerColor =>
      isDarkMode ? AppColors.darkDanger : AppColors.lightDanger;
  Color get infoColor =>
      isDarkMode ? AppColors.darkInfo : AppColors.lightInfo;

  // Metin seffaflik varyasyonlari (Acik modda okunabilirligi korur)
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
