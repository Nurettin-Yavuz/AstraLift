import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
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
  final _adSoyadFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _sifreFocusNode = FocusNode();
  final _sifreTekrarFocusNode = FocusNode();
  final _authService = AuthService();

  bool _yukleniyor = false;
  bool _sifreGoster = false;

  @override
  void dispose() {
    _adSoyadKontrolcu.dispose();
    _emailKontrolcu.dispose();
    _sifreKontrolcu.dispose();
    _sifreTekrarKontrolcu.dispose();
    _adSoyadFocusNode.dispose();
    _emailFocusNode.dispose();
    _sifreFocusNode.dispose();
    _sifreTekrarFocusNode.dispose();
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
      if (!mounted) return;

      if (userCred != null && userCred.user != null) {
        final user = userCred.user!;
        if (!user.emailVerified) {
          AppLogger.nav('Kayit', '-> EPostaDogrulama');
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => EPostaDogrulamaEkrani(email: user.email),
            ),
            (route) => false,
          );
        } else {
          AppLogger.nav('Kayit', '-> ProfilTamamlama');
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => const ProfilTamamlamaEkrani(),
            ),
            (route) => false,
          );
        }
      }
    } catch (e, st) {
      AppLogger.error('Kayit', 'Kayıt hatası', e, st);
      if (!mounted) return;
      _hataGoster(AppFailure.fromException(e).message);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _hataGoster(String mesaj) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                mesaj,
                style: AppFonts.nunito(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: context.dangerColor,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdBorder),
        margin: const EdgeInsets.all(AppSpacing.lg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.textColor,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'YENİ BİR HESAP AÇ',
                        style: AppFonts.barlowCondensed(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: context.textColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Arenadaki rütbeni kazanmak için kaydol.',
                        style: AppFonts.nunito(
                          fontSize: 14,
                          color: context.mutedTextColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      AppCard(
                        radius: AppRadius.xl,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _adSoyadKontrolcu,
                              focusNode: _adSoyadFocusNode,
                              label: 'Ad Soyad',
                              keyboardType: TextInputType.name,
                              textInputAction: TextInputAction.next,
                              fillColor: context.surfaceElevatedColor,
                              focusedBorderColor: context.primaryColor,
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: context.primaryColor,
                                size: 20,
                              ),
                              onFieldSubmitted: (_) {
                                FocusScope.of(context)
                                    .requestFocus(_emailFocusNode);
                              },
                              validator: InputValidator.validateDisplayName,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _emailKontrolcu,
                              focusNode: _emailFocusNode,
                              label: 'E-Posta',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              fillColor: context.surfaceElevatedColor,
                              focusedBorderColor: context.primaryColor,
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: context.primaryColor,
                                size: 20,
                              ),
                              onFieldSubmitted: (_) {
                                FocusScope.of(context)
                                    .requestFocus(_sifreFocusNode);
                              },
                              validator: InputValidator.validateEmail,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _sifreKontrolcu,
                              focusNode: _sifreFocusNode,
                              label: 'Şifre',
                              obscureText: !_sifreGoster,
                              textInputAction: TextInputAction.next,
                              fillColor: context.surfaceElevatedColor,
                              focusedBorderColor: context.primaryColor,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: context.primaryColor,
                                size: 20,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _sifreGoster
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: context.mutedTextColor,
                                  size: 20,
                                ),
                                onPressed: () {
                                  setState(() => _sifreGoster = !_sifreGoster);
                                },
                              ),
                              onFieldSubmitted: (_) {
                                FocusScope.of(context)
                                    .requestFocus(_sifreTekrarFocusNode);
                              },
                              validator: (value) =>
                                  InputValidator.validatePassword(
                                value,
                                forSignUp: true,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _sifreTekrarKontrolcu,
                              focusNode: _sifreTekrarFocusNode,
                              label: 'Şifre Tekrar',
                              obscureText: !_sifreGoster,
                              textInputAction: TextInputAction.done,
                              fillColor: context.surfaceElevatedColor,
                              focusedBorderColor: context.primaryColor,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: context.primaryColor,
                                size: 20,
                              ),
                              onFieldSubmitted: (_) {
                                if (!_yukleniyor) _kaydol();
                              },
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
                            const SizedBox(height: AppSpacing.xl),
                            AppButton(
                              label: 'KAYDOL',
                              isLoading: _yukleniyor,
                              isFullWidth: true,
                              onPressed: _yukleniyor ? null : _kaydol,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(
                            'Zaten hesabın var mı?',
                            style: AppFonts.nunito(
                              color: context.mutedTextColor,
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: _yukleniyor
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              foregroundColor: context.primaryColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                              ),
                            ),
                            child: Text(
                              'Giriş Yap',
                              style: AppFonts.nunito(
                                color: context.primaryColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
