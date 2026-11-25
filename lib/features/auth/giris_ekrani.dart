import 'dart:async';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/security/auth_helpers.dart';
import '../../core/security/input_validator.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import 'kayit_ekrani.dart';
import '../home/home_screen.dart';
import 'profil_tamamlama_ekrani.dart';
import 'e_posta_dogrulama_ekrani.dart';
import 'sifre_sifirlama_ekrani.dart';

class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> with ScreenLogger {
  @override
  String get screenTag => 'Giris';

  final _formKey = GlobalKey<FormState>();
  final _emailKontrolcu = TextEditingController();
  final _sifreKontrolcu = TextEditingController();
  final _authService = AuthService();

  bool _yukleniyor = false;
  bool _sifreGoster = false;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    // PASSWORD_RECOVERY deep link bu ekran açıkken gelirse yakala
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery && mounted) {
          AppLogger.action('Giris', 'PASSWORD_RECOVERY → SifreSifirlama');
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const SifreSifirlamaEkrani()),
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _emailKontrolcu.dispose();
    _sifreKontrolcu.dispose();
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _yonlendir(AuthUser user) async {
    AppLogger.action('Giris', 'Giriş sonrası yönlendirme: ${user.uid}');
    if (requiresEmailVerification(user)) {
      AppLogger.nav('Giris', '→ E-postaDoğrulama');
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => EPostaDogrulamaEkrani(email: user.email),
          ),
        );
      }
      return;
    }

    // Bildirim izni iste
    await NotificationService().requestPermissions();

    final profile = await DatabaseService().getUserProfile(user.uid);
    if (mounted) {
      if (profile != null) {
        if (profile.isProfileCompleted) {
          AppLogger.nav('Giris', '→ AnaEkran');
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const AnaEkran()),
          );
        } else {
          AppLogger.nav('Giris', '→ ProfilTamamlama');
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const ProfilTamamlamaEkrani()),
          );
        }
      } else {
        AppLogger.nav('Giris', '→ ProfilTamamlama (profil yok)');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const ProfilTamamlamaEkrani()),
        );
      }
    }
  }

  Future<void> _girisYap() async {
    if (!_formKey.currentState!.validate()) return;

    AppLogger.action('Giris', 'E-posta ile giriş denemesi');
    setState(() => _yukleniyor = true);

    try {
      final userCred = await _authService.signInWithEmail(
        _emailKontrolcu.text.trim(),
        _sifreKontrolcu.text,
      );

      if (userCred != null && userCred.user != null && mounted) {
        if (!userCred.user!.emailVerified) {
          await _authService.sendEmailVerification();
        }
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'E-posta giriş hatası', e, st);
      if (mounted) {
        String hataMesaji = 'Giriş yapılamadı. Bilgilerinizi kontrol edin.';
        final errStr = e.toString().toLowerCase();
        if (errStr.contains('user-not-found') ||
            errStr.contains('wrong-password') ||
            errStr.contains('invalid-credential') ||
            errStr.contains('invalid login credentials') ||
            errStr.contains('invalid_credentials')) {
          hataMesaji = 'E-posta veya şifre hatalı.';
        } else if (errStr.contains('network-request-failed')) {
          hataMesaji = 'İnternet bağlantınızı kontrol edin.';
        } else if (errStr.contains('over_email_send_rate_limit') ||
            errStr.contains('rate limit exceeded') ||
            errStr.contains('429')) {
          hataMesaji = 'Çok fazla deneme yapıldı. Lütfen biraz bekleyin.';
        }
        _hataGoster(hataMesaji);
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _googleIleGiris() async {
    AppLogger.action('Giris', 'Google ile giriş denemesi');
    setState(() => _yukleniyor = true);
    try {
      final userCred = await _authService.signInWithGoogle();
      if (userCred != null && userCred.user != null && mounted) {
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'Google giriş hatası', e, st);
      if (mounted && !e.toString().contains('sign_in_canceled')) {
        _hataGoster('Google ile giriş yapılırken bir sorun oluştu.');
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _appleIleGiris() async {
    AppLogger.action('Giris', 'Apple ile giriş denemesi');
    setState(() => _yukleniyor = true);
    try {
      final userCred = await _authService.signInWithApple();
      if (userCred != null && userCred.user != null && mounted) {
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'Apple giriş hatası', e, st);
      if (mounted && !e.toString().contains('sign_in_canceled')) {
        _hataGoster('Apple ile giriş yapılırken bir sorun oluştu.');
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _sifremiUnuttum() async {
    final email = _emailKontrolcu.text.trim();
    if (email.isEmpty) {
      _hataGoster('Şifre sıfırlama linki için önce e-posta adresinizi yazın.');
      return;
    }

    setState(() => _yukleniyor = true);
    try {
      await _authService.sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Şifre sıfırlama e-postası gönderildi. Kutunuzu kontrol edin.',
              style: AppFonts.nunito(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF66BB6A),
          ),
        );
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'Şifre sıfırlama hatası', e, st);
      if (mounted) {
        _hataGoster('E-posta adresi bulunamadı.');
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _hataGoster(String mesaj) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mesaj,
                style: AppFonts.nunito(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFEF5350),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Arka plan gradyanları
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.secondaryColor.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.primaryColor.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Ana içerik
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo ve Başlık
                      Center(
                        child: Icon(
                          Icons.fitness_center_rounded,
                          color: context.secondaryColor,
                          size: 56,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text(
                          'ASTRA LIFT',
                          style: AppFonts.barlowCondensed(
                            fontSize: 40,
                            letterSpacing: 8,
                            color: context.textColor,
                          ),
                        ),
                      ),
                      Center(
                        child: Text(
                          'ARENAYA GİRİŞ YAP',
                          style: AppFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.textColor54,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),

                      // E-posta kutusu
                      TextFormField(
                        controller: _emailKontrolcu,
                        keyboardType: TextInputType.emailAddress,
                        style: AppFonts.nunito(color: context.textColor),
                        contextMenuBuilder: (context, editableTextState) {
                          return AdaptiveTextSelectionToolbar.editableText(
                            editableTextState: editableTextState,
                          );
                        },
                        decoration: _inputDekorasyonu(
                          label: 'E-Posta',
                          ikon: Icons.mail_outline_rounded,
                        ),
                        validator: InputValidator.validateEmail,
                      ),
                      const SizedBox(height: 20),

                      // Şifre kutusu
                      TextFormField(
                        controller: _sifreKontrolcu,
                        obscureText: !_sifreGoster,
                        style: AppFonts.nunito(color: context.textColor),
                        contextMenuBuilder: (context, editableTextState) {
                          return AdaptiveTextSelectionToolbar.editableText(
                            editableTextState: editableTextState,
                          );
                        },
                        decoration: _inputDekorasyonu(
                          label: 'Şifre',
                          ikon: Icons.lock_outline_rounded,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _sifreGoster
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: context.textColor54,
                            ),
                            onPressed: () {
                              setState(() => _sifreGoster = !_sifreGoster);
                            },
                          ),
                        ),
                        validator: (value) =>
                            InputValidator.validatePassword(value),
                      ),

                      // Şifremi Unuttum butonu
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _yukleniyor ? null : _sifremiUnuttum,
                          child: Text(
                            'Şifremi Unuttum',
                            style: AppFonts.nunito(
                              color: context.secondaryColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Giriş butonu
                      GestureDetector(
                        onTap: _yukleniyor ? null : _girisYap,
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: context.primaryColor,
                            boxShadow: [
                              BoxShadow(
                                color: context.primaryColor.withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: _yukleniyor
                                ? SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        context.onPrimaryColor,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'GİRİŞ YAP',
                                    style: AppFonts.nunito(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: context.onPrimaryColor,
                                      letterSpacing: 1,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // "Veya" ayracı
                      Row(
                        children: [
                          Expanded(child: Divider(color: context.textColor10)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'Veya bununla devam et',
                              style: AppFonts.nunito(
                                color: context.textColor30,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: context.textColor10)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Sosyal Giriş Butonları (Google & Apple)
                      Row(
                        children: [
                          // Google
                          Expanded(
                            child: _sosyalGirisButonu(
                              logo: 'assets/images/google_logo.png',
                              etiket: 'Google',
                              onTap: _yukleniyor ? null : _googleIleGiris,
                              iconFallback: Icons.g_mobiledata_rounded,
                            ),
                          ),
                          if (Theme.of(context).platform == TargetPlatform.iOS) ...[
                            const SizedBox(width: 16),
                            // Apple
                            Expanded(
                              child: _sosyalGirisButonu(
                                logo: 'assets/images/apple_logo.png',
                                etiket: 'Apple',
                                onTap: _yukleniyor ? null : _appleIleGiris,
                                iconFallback: Icons.apple_rounded,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 32),

                      // Üye Değil misiniz?
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Arenaya yeni misin? ',
                            style: AppFonts.nunito(color: context.textColor54),
                          ),
                          GestureDetector(
                            onTap: _yukleniyor
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => const KayitEkrani(),
                                      ),
                                    );
                                  },
                            child: Text(
                              'Hesap Oluştur',
                              style: AppFonts.nunito(
                                color: context.secondaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDekorasyonu({
    required String label,
    required IconData ikon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: AppFonts.nunito(color: context.textColor38, fontSize: 14),
      prefixIcon: Icon(ikon, color: context.secondaryColor, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: context.cardColor,
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: context.textColor10),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: context.secondaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFEF5350)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFEF5350), width: 1.5),
      ),
    );
  }

  Widget _sosyalGirisButonu({
    required String logo,
    required String etiket,
    required VoidCallback? onTap,
    required IconData iconFallback,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: context.cardColor,
          border: Border.all(color: context.textColor10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(iconFallback, color: context.textColor, size: 26),
            const SizedBox(width: 10),
            Text(
              etiket,
              style: AppFonts.nunito(
                color: context.textColor,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
