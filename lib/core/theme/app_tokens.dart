import 'package:flutter/material.dart';

/// AstraLift tasarim sistemi bosluk (spacing) tokenlari.
///
/// 4dp tabanli ritmik olcek kullanir. Tum padding, margin ve gap degerleri
/// bu tokenlar uzerinden yonetilir.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  /// Standart yatay ekran kenar boslugu.
  static const EdgeInsets screenHorizontal = EdgeInsets.symmetric(
    horizontal: lg,
  );

  /// Standart kart ic boslugu.
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);
}

/// AstraLift tasarim sistemi kose yuvarlama (radius) tokenlari.
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 999.0;

  static const BorderRadius smBorder = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdBorder = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgBorder = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlBorder = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius xxlBorder = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius pillBorder = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// AstraLift animasyon sure ve egri tokenlari.
class AppDurations {
  AppDurations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);

  /// Standart mikro gecis egrisi.
  static const Curve standardCurve = Curves.easeInOutCubic;

  /// Giris ve acilis gecis egrisi.
  static const Curve enterCurve = Curves.easeOutCubic;

  /// Cikis ve kapanis gecis egrisi.
  static const Curve exitCurve = Curves.easeInCubic;

  /// Keskin ve akici tepki egrisi.
  static const Curve snappyCurve = Curves.easeOutQuart;
}

/// 60-30-10 renk oranina gore yapilandirilmis tema renk rolleri.
///
/// - %60: Ana arka plan (Obsidyen / Isvicre kirik beyazi)
/// - %30: Yuzey ve kartlar (Titanyum / Saf beyaz)
/// - %10: Imza vurgu ve aktif aksiyon renkleri
class AppColors {
  AppColors._();

  /// Standart 1px ince yuzey kenarlik kalinligi.
  static const double hairlineBorderWidth = 1.0;

  // --- Koyu Tema (Dark Mode) ---
  // %60 Arka Plan
  static const Color darkBackground = Color(0xFF0C0C0E);
  // %30 Yuzey / Kart
  static const Color darkSurface = Color(0xFF17171C);
  static const Color darkSurfaceElevated = Color(0xFF1F1F26);
  // %10 Vurgu / Aktif
  static const Color darkPrimary = Color(0xFFF43F5E);
  static const Color darkSecondary = Color(0xFF38BDF8);
  // Tipografi & Kenarliklar
  static const Color darkText = Color(0xFFF4F4F5);
  static const Color darkMutedText = Color(0xFFA1A1AA);
  static const Color darkBorder = Color(0x14F4F4F5);
  static const Color darkBorderStrong = Color(0x29F4F4F5);
  static const Color darkDivider = Color(0x14F4F4F5);

  // --- Acik Tema (Light Mode) ---
  // %60 Arka Plan
  static const Color lightBackground = Color(0xFFF8FAFC);
  // %30 Yuzey / Kart
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F5F9);
  // %10 Vurgu / Aktif
  static const Color lightPrimary = Color(0xFFE11D48);
  static const Color lightSecondary = Color(0xFF0284C7);
  // Tipografi & Kenarliklar
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightMutedText = Color(0xFF64748B);
  static const Color lightBorder = Color(0x140F172A);
  static const Color lightBorderStrong = Color(0x240F172A);
  static const Color lightDivider = Color(0x140F172A);

  // --- Semantik Renkler (Koyu) ---
  static const Color darkSuccess = Color(0xFF22C55E);
  static const Color darkWarning = Color(0xFFF59E0B);
  static const Color darkDanger = Color(0xFFEF4444);
  static const Color darkInfo = Color(0xFF38BDF8);

  // --- Semantik Renkler (Acik) ---
  static const Color lightSuccess = Color(0xFF16A34A);
  static const Color lightWarning = Color(0xFFD97706);
  static const Color lightDanger = Color(0xFFDC2626);
  static const Color lightInfo = Color(0xFF0284C7);
}
