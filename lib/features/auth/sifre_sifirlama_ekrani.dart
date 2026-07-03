import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../core/security/input_validator.dart';
import '../../core/utils/app_logger.dart';
import 'giris_ekrani.dart';

class SifreSifirlamaEkrani extends StatefulWidget {
  const SifreSifirlamaEkrani({super.key});

  @override
  State<SifreSifirlamaEkrani> createState() => _SifreSifirlamaEkraniState();
}

class _SifreSifirlamaEkraniState extends State<SifreSifirlamaEkrani> {
  final _formKey = GlobalKey<FormState>();
  final _sifreKontrolcu = TextEditingController();
  final _sifreTekrarKontrolcu = TextEditingController();
  bool _yukleniyor = false;
  bool _sifreGoster = false;
  bool _sifreTekrarGoster = false;

  @override
  void dispose() {
    _sifreKontrolcu.dispose();
    _sifreTekrarKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _sifreyiGuncelle() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _yukleniyor = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _sifreKontrolcu.text),
      );
      AppLogger.success('SifreSifirla', 'Şifre başarıyla güncellendi');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Şifreniz başarıyla güncellendi! Giriş yapabilirsiniz.',
              style: AppFonts.nunito(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF66BB6A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          await Supabase.instance.client.auth.signOut();
        }
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const GirisEkrani()),
            (_) => false,
          );
        }
      }
    } catch (e, st) {
      AppLogger.error('SifreSifirla', 'Şifre güncelleme hatası', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Şifre güncellenemedi. Lütfen tekrar deneyin.',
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
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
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
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.secondaryColor.withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            left: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.primaryColor.withValues(alpha: 0.07),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // İkon
                      Center(
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.secondaryColor.withValues(alpha: 0.12),
                          ),
                          child: Icon(
                            Icons.lock_reset_rounded,
                            color: context.secondaryColor,
                            size: 40,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Başlık
                      Center(
                        child: Text(
                          'YENİ ŞİFRE',
                          style: AppFonts.barlowCondensed(
                            fontSize: 32,
                            letterSpacing: 6,
                            color: context.textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Hesabınız için yeni bir şifre belirleyin.',
                          style: AppFonts.nunito(
                            fontSize: 13,
                            color: context.textColor54,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Yeni Şifre
                      TextFormField(
                        controller: _sifreKontrolcu,
                        obscureText: !_sifreGoster,
                        style: AppFonts.nunito(color: context.textColor),
                        decoration: _inputDekorasyonu(
                          label: 'Yeni Şifre',
                          ikon: Icons.lock_outline_rounded,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _sifreGoster
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: context.textColor54,
                            ),
                            onPressed: () =>
                                setState(() => _sifreGoster = !_sifreGoster),
                          ),
                        ),
                        validator: (v) => InputValidator.validatePassword(v),
                      ),
                      const SizedBox(height: 20),

                      // Şifre Tekrar
                      TextFormField(
                        controller: _sifreTekrarKontrolcu,
                        obscureText: !_sifreTekrarGoster,
                        style: AppFonts.nunito(color: context.textColor),
                        decoration: _inputDekorasyonu(
                          label: 'Şifre Tekrar',
                          ikon: Icons.lock_outline_rounded,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _sifreTekrarGoster
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: context.textColor54,
                            ),
                            onPressed: () => setState(
                                () => _sifreTekrarGoster = !_sifreTekrarGoster),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Şifrenizi tekrar girin.';
                          }
                          if (v != _sifreKontrolcu.text) {
                            return 'Şifreler eşleşmiyor.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),

                      // Güncelle Butonu
                      GestureDetector(
                        onTap: _yukleniyor ? null : _sifreyiGuncelle,
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: context.primaryColor,
                            boxShadow: [
                              BoxShadow(
                                color: context.primaryColor
                                    .withValues(alpha: 0.25),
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
                                      valueColor:
                                          AlwaysStoppedAnimation<Color>(
                                              context.onPrimaryColor),
                                    ),
                                  )
                                : Text(
                                    'ŞİFREYİ GÜNCELLE',
                                    style: AppFonts.nunito(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: context.onPrimaryColor,
                                      letterSpacing: 1,
                                    ),
                                  ),
                          ),
                        ),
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
}
