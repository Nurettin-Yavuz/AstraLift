import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../../core/security/input_validator.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import 'e_posta_dogrulama_ekrani.dart';
import 'profil_tamamlama_ekrani.dart';

class KayitEkrani extends StatefulWidget {
  const KayitEkrani({super.key});

  @override
  State<KayitEkrani> createState() => _KayitEkraniState();
}

class _KayitEkraniState extends State<KayitEkrani> with ScreenLogger {
  @override
  String get screenTag => 'Kayit';

  final _formKey = GlobalKey<FormState>();
  final _adSoyadKontrolcu = TextEditingController();
  final _emailKontrolcu = TextEditingController();
  final _sifreKontrolcu = TextEditingController();
  final _sifreTekrarKontrolcu = TextEditingController();
  final _authService = AuthService();

  bool _yukleniyor = false;
  bool _sifreGoster = false;

  @override
  void dispose() {
    _adSoyadKontrolcu.dispose();
    _emailKontrolcu.dispose();
    _sifreKontrolcu.dispose();
    _sifreTekrarKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _kaydol() async {
    if (_yukleniyor) return;
    if (!_formKey.currentState!.validate()) return;

    AppLogger.action('Kayit', 'Kayıt denemesi');
    setState(() => _yukleniyor = true);

    try {
      final email = _emailKontrolcu.text.trim();
      final userCred = await _authService.signUpWithEmail(
        email,
        _sifreKontrolcu.text,
        _adSoyadKontrolcu.text.trim(),
      );

      if (userCred != null && userCred.user != null && mounted) {
        final user = userCred.user!;
        // E-posta doğrulaması gerekiyorsa doğrulama ekranına yönlendir
        if (!user.emailVerified) {
          AppLogger.nav('Kayit', '→ EPostaDogrulama');
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => EPostaDogrulamaEkrani(email: user.email),
              ),
              (route) => false,
            );
          }
        } else {
          AppLogger.nav('Kayit', '→ ProfilTamamlama');
          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const ProfilTamamlamaEkrani(),
              ),
              (route) => false,
            );
          }
        }
      }
    } catch (e, st) {
      AppLogger.error('Kayit', 'Kayıt hatası', e, st);
      if (mounted) {
        String hataMesaji = 'Kayıt işlemi başarısız oldu. Lütfen tekrar deneyin.';
        final errStr = e.toString().toLowerCase();
        if (errStr.contains('over_email_send_rate_limit') ||
            errStr.contains('rate limit exceeded') ||
            errStr.contains('429')) {
          hataMesaji =
              'Çok fazla e-posta gönderildi (Rate limit aşıldı). Lütfen birkaç dakika bekleyin veya daha sonra tekrar deneyin.';
        } else if (errStr.contains('user_already_exists') ||
            errStr.contains('already registered') ||
            errStr.contains('email-already-in-use')) {
          hataMesaji = 'Bu e-posta adresiyle zaten bir hesap bulunuyor.';
        } else if (errStr.contains('invalid-email') ||
            errStr.contains('invalid email') ||
            errStr.contains('validation_failed')) {
          hataMesaji = 'Geçersiz bir e-posta adresi girdiniz.';
        } else if (errStr.contains('weak-password') ||
            errStr.contains('weak_password') ||
            errStr.contains('password')) {
          hataMesaji =
              'Şifreniz kurallara uymuyor. En az 8 karakter, bir harf ve bir rakam girin.';
        }
        _hataGoster(hataMesaji);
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          // Arka plan gradyanı
          Positioned(
            top: -50,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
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

          // İçerik
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'YENİ BİR HESAP AÇ',
                        style: AppFonts.barlowCondensed(
                          fontSize: 36,
                          letterSpacing: 4,
                          color: context.textColor,
                        ),
                      ),
                      Text(
                        'Arenadaki rütbeni kazanmak için kaydol.',
                        style: AppFonts.nunito(
                          fontSize: 14,
                          color: context.textColor54,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Ad Soyad
                      TextFormField(
                        controller: _adSoyadKontrolcu,
                        keyboardType: TextInputType.name,
                        style: AppFonts.nunito(color: context.textColor),
                        decoration: _inputDekorasyonu(
                          label: 'Ad Soyad',
                          ikon: Icons.person_outline_rounded,
                        ),
                        validator: InputValidator.validateDisplayName,
                      ),
                      const SizedBox(height: 20),

                      // E-posta
                      TextFormField(
                        controller: _emailKontrolcu,
                        keyboardType: TextInputType.emailAddress,
                        style: AppFonts.nunito(color: context.textColor),
                        decoration: _inputDekorasyonu(
                          label: 'E-Posta',
                          ikon: Icons.mail_outline_rounded,
                        ),
                        validator: InputValidator.validateEmail,
                      ),
                      const SizedBox(height: 20),

                      // Şifre
                      TextFormField(
                        controller: _sifreKontrolcu,
                        obscureText: !_sifreGoster,
                        style: AppFonts.nunito(color: context.textColor),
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
                        validator: (value) => InputValidator.validatePassword(
                          value,
                          forSignUp: true,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Şifre Tekrar
                      TextFormField(
                        controller: _sifreTekrarKontrolcu,
                        obscureText: !_sifreGoster,
                        style: AppFonts.nunito(color: context.textColor),
                        decoration: _inputDekorasyonu(
                          label: 'Şifre Tekrar',
                          ikon: Icons.lock_outline_rounded,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Şifre onayı gerekli.';
                          }
                          if (value != _sifreKontrolcu.text) {
                            return 'Şifreler eşleşmiyor.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 36),

                      GestureDetector(
                        onTap: _yukleniyor ? null : _kaydol,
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
                                    'KAYDOL',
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
                      const SizedBox(height: 24),

                      // Giriş ekranına dön
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Zaten hesabın var mı? ',
                            style: AppFonts.nunito(color: context.textColor54),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Text(
                              'Giriş Yap',
                              style: AppFonts.nunito(
                                color: context.primaryColor,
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
      prefixIcon: Icon(ikon, color: context.primaryColor, size: 20),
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
        borderSide: BorderSide(color: context.primaryColor, width: 1.5),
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
}
