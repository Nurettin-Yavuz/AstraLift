import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final _sifreFocusNode = FocusNode();
  final _sifreTekrarFocusNode = FocusNode();

  bool _yukleniyor = false;
  bool _sifreGoster = false;
  bool _sifreTekrarGoster = false;

  @override
  void dispose() {
    _sifreKontrolcu.dispose();
    _sifreTekrarKontrolcu.dispose();
    _sifreFocusNode.dispose();
    _sifreTekrarFocusNode.dispose();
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
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Şifreniz başarıyla güncellendi! Giriş yapabilirsiniz.',
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: context.successColor,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdBorder),
          margin: const EdgeInsets.all(AppSpacing.lg),
        ),
      );

      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;

      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GirisEkrani()),
        (_) => false,
      );
    } catch (e, st) {
      AppLogger.error('SifreSifirla', 'Şifre güncelleme hatası', e, st);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  AppFailure.fromException(e).message,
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
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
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
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.xlBorder,
                            color: context.surfaceElevatedColor,
                            border: Border.all(
                              color: context.surfaceBorderColor,
                              width: AppColors.hairlineBorderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.lock_reset_rounded,
                            color: context.secondaryColor,
                            size: 34,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'YENİ ŞİFRE',
                        textAlign: TextAlign.center,
                        style: AppFonts.barlowCondensed(
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                          color: context.textColor,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Hesabınız için yeni bir şifre belirleyin.',
                        textAlign: TextAlign.center,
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
                              controller: _sifreKontrolcu,
                              focusNode: _sifreFocusNode,
                              label: 'Yeni Şifre',
                              obscureText: !_sifreGoster,
                              textInputAction: TextInputAction.next,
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
                                onPressed: () =>
                                    setState(() => _sifreGoster = !_sifreGoster),
                              ),
                              onFieldSubmitted: (_) {
                                FocusScope.of(context)
                                    .requestFocus(_sifreTekrarFocusNode);
                              },
                              validator: (v) =>
                                  InputValidator.validatePassword(v),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              controller: _sifreTekrarKontrolcu,
                              focusNode: _sifreTekrarFocusNode,
                              label: 'Şifre Tekrar',
                              obscureText: !_sifreTekrarGoster,
                              textInputAction: TextInputAction.done,
                              fillColor: context.surfaceElevatedColor,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: context.secondaryColor,
                                size: 20,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _sifreTekrarGoster
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: context.mutedTextColor,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _sifreTekrarGoster =
                                      !_sifreTekrarGoster,
                                ),
                              ),
                              onFieldSubmitted: (_) {
                                if (!_yukleniyor) _sifreyiGuncelle();
                              },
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
                            const SizedBox(height: AppSpacing.xl),
                            AppButton(
                              label: 'ŞİFREYİ GÜNCELLE',
                              isLoading: _yukleniyor,
                              isFullWidth: true,
                              onPressed: _yukleniyor ? null : _sifreyiGuncelle,
                            ),
                          ],
                        ),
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
