import 'dart:async';
import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import '../../core/services/auth_service.dart';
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
  final _emailFocusNode = FocusNode();
  final _sifreFocusNode = FocusNode();
  final _authService = AuthService();

  bool _yukleniyor = false;
  bool _sifreGoster = false;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery && mounted) {
          AppLogger.action('Giris', 'PASSWORD_RECOVERY -> SifreSifirlama');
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
    _emailFocusNode.dispose();
    _sifreFocusNode.dispose();
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _yonlendir(AuthUser user) async {
    AppLogger.action('Giris', 'Giriş sonrası yönlendirme: ${user.uid}');
    if (requiresEmailVerification(user)) {
      AppLogger.nav('Giris', '-> E-postaDoğrulama');
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => EPostaDogrulamaEkrani(email: user.email),
        ),
      );
      return;
    }

    await NotificationService().requestPermissions();
    if (!mounted) return;

    final profile = await DatabaseService().getUserProfile(user.uid);
    if (!mounted) return;

    if (profile != null && profile.isProfileCompleted) {
      AppLogger.nav('Giris', '-> AnaEkran');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AnaEkran()),
      );
    } else {
      AppLogger.nav(
        'Giris',
        profile != null
            ? '-> ProfilTamamlama'
            : '-> ProfilTamamlama (profil yok)',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const ProfilTamamlamaEkrani()),
      );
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
      if (!mounted) return;

      if (userCred != null && userCred.user != null) {
        if (!userCred.user!.emailVerified) {
          await _authService.sendEmailVerification();
          if (!mounted) return;
        }
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'E-posta giriş hatası', e, st);
      if (!mounted) return;
      _hataGoster(AppFailure.fromException(e).message);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _googleIleGiris() async {
    AppLogger.action('Giris', 'Google ile giriş denemesi');
    setState(() => _yukleniyor = true);
    try {
      final userCred = await _authService.signInWithGoogle();
      if (!mounted) return;
      if (userCred != null && userCred.user != null) {
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'Google giriş hatası', e, st);
      if (!mounted) return;
      if (!e.toString().contains('sign_in_canceled')) {
        _hataGoster(AppFailure.fromException(e).message);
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
      if (!mounted) return;
      if (userCred != null && userCred.user != null) {
        await _yonlendir(userCred.user!);
      }
    } catch (e, st) {
      AppLogger.error('Giris', 'Apple giriş hatası', e, st);
      if (!mounted) return;
      if (!e.toString().contains('sign_in_canceled')) {
        _hataGoster(AppFailure.fromException(e).message);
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Şifre sıfırlama e-postası gönderildi. Kutunuzu kontrol edin.',
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: context.successColor,
        ),
      );
    } catch (e, st) {
      AppLogger.error('Giris', 'Şifre sıfırlama hatası', e, st);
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
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xxl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.lgBorder,
                            color: context.surfaceElevatedColor,
                            border: Border.all(
                              color: context.surfaceBorderColor,
                              width: AppColors.hairlineBorderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.fitness_center_rounded,
                            color: context.secondaryColor,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'ASTRA LIFT',
                        textAlign: TextAlign.center,
                        style: AppFonts.barlowCondensed(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 6,
                          color: context.textColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'ARENAYA GİRİŞ YAP',
                        textAlign: TextAlign.center,
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.mutedTextColor,
                          letterSpacing: 1.2,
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
                              controller: _emailKontrolcu,
                              focusNode: _emailFocusNode,
                              label: 'E-Posta',
                              hint: 'ornek@eposta.com',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              fillColor: context.surfaceElevatedColor,
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: context.secondaryColor,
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
                              textInputAction: TextInputAction.done,
                              fillColor: context.surfaceElevatedColor,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: context.secondaryColor,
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
                                if (!_yukleniyor) _girisYap();
                              },
                              validator: (value) =>
                                  InputValidator.validatePassword(value),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _yukleniyor ? null : _sifremiUnuttum,
                                style: TextButton.styleFrom(
                                  foregroundColor: context.secondaryColor,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                ),
                                child: Text(
                                  'Şifremi Unuttum',
                                  style: AppFonts.nunito(
                                    color: context.secondaryColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppButton(
                              label: 'GİRİŞ YAP',
                              isLoading: _yukleniyor,
                              isFullWidth: true,
                              onPressed: _yukleniyor ? null : _girisYap,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpacing.xl),

                      Row(
                        children: [
                          Expanded(child: Divider(color: context.dividerColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                            ),
                            child: Text(
                              'VEYA BUNUNLA DEVAM ET',
                              style: AppFonts.nunito(
                                color: context.mutedTextColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: context.dividerColor)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Google',
                              variant: AppButtonVariant.secondary,
                              icon: Icons.g_mobiledata_rounded,
                              isFullWidth: true,
                              onPressed: _yukleniyor ? null : _googleIleGiris,
                            ),
                          ),
                          if (Theme.of(context).platform ==
                              TargetPlatform.iOS) ...[
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppButton(
                                label: 'Apple',
                                variant: AppButtonVariant.secondary,
                                icon: Icons.apple_rounded,
                                isFullWidth: true,
                                onPressed: _yukleniyor ? null : _appleIleGiris,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(
                            'Arenaya yeni misin?',
                            style: AppFonts.nunito(
                              color: context.mutedTextColor,
                              fontSize: 14,
                            ),
                          ),
                          TextButton(
                            onPressed: _yukleniyor
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const KayitEkrani(),
                                      ),
                                    );
                                  },
                            style: TextButton.styleFrom(
                              foregroundColor: context.secondaryColor,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                              ),
                            ),
                            child: Text(
                              'Hesap Oluştur',
                              style: AppFonts.nunito(
                                color: context.secondaryColor,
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
