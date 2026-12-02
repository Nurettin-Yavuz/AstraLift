import 'dart:async';
import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/database_service.dart';
import 'profil_tamamlama_ekrani.dart';
import 'giris_ekrani.dart';
import '../home/home_screen.dart';

class EPostaDogrulamaEkrani extends StatefulWidget {
  final String email;
  const EPostaDogrulamaEkrani({super.key, required this.email});

  @override
  State<EPostaDogrulamaEkrani> createState() => _EPostaDogrulamaEkraniState();
}

class _EPostaDogrulamaEkraniState extends State<EPostaDogrulamaEkrani>
    with SingleTickerProviderStateMixin {
  final _databaseService = DatabaseService();
  final _authService = AuthService();

  bool _yukleniyor = false;
  int _kalanSure = 60;
  Timer? _timer;

  late AnimationController _animKontrolcu;
  late Animation<double> _ikonOlcek;

  @override
  void initState() {
    super.initState();
    _zamanlayiciBaslat();

    _animKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _ikonOlcek = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(
        parent: _animKontrolcu,
        curve: AppDurations.standardCurve,
      ),
    );
  }

  void _zamanlayiciBaslat() {
    setState(() => _kalanSure = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_kalanSure > 0) {
        setState(() => _kalanSure--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _linkiYenidenGonder() async {
    if (_kalanSure > 0) return;

    setState(() => _yukleniyor = true);
    try {
      await _authService.sendEmailVerification();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Doğrulama linki e-postanıza yeniden gönderildi.',
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: context.successColor,
        ),
      );
      _zamanlayiciBaslat();
    } catch (e) {
      if (!mounted) return;
      _hataGoster(AppFailure.fromException(e).message);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _dogrulamayiKontrolEt() async {
    setState(() => _yukleniyor = true);

    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        await currentUser.reload();
        if (!mounted) return;

        final updatedUser = _authService.currentUser;
        if (updatedUser != null && updatedUser.emailVerified) {
          await _databaseService.verifyUserEmail(updatedUser.uid);
          if (!mounted) return;

          final profile = await _databaseService.getUserProfile(updatedUser.uid);
          if (!mounted) return;

          if (profile != null && profile.isProfileCompleted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const AnaEkran()),
              (route) => false,
            );
          } else {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const ProfilTamamlamaEkrani(),
              ),
              (route) => false,
            );
          }
        } else {
          if (!mounted) return;
          _hataGoster(
            'E-posta adresiniz henüz doğrulanmamış. Lütfen gelen kutunuzdaki onay linkine tıklayın.',
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      _hataGoster(AppFailure.fromException(e).message);
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _iptalVeGeriDon() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlBorder),
        title: Text(
          'Doğrulamayı İptal Et',
          style: AppFonts.barlowCondensed(
            fontSize: 24,
            color: context.textColor,
            letterSpacing: 1,
          ),
        ),
        content: Text(
          'Doğrulama adımından çıkmak istiyor musunuz? Hesabınıza giriş yapabilmek için e-postanızı doğrulamanız gerekmektedir.',
          style: AppFonts.nunito(fontSize: 14, color: context.mutedTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Geri Dön',
              style: AppFonts.nunito(
                color: context.mutedTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'İptal Et ve Çık',
              style: AppFonts.nunito(
                color: context.dangerColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (confirm == true) {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const GirisEkrani()),
        (route) => false,
      );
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
          onPressed: _iptalVeGeriDon,
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xxl,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: RepaintBoundary(
                        child: ScaleTransition(
                          scale: _ikonOlcek,
                          child: Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.primaryColor.withValues(alpha: 0.1),
                              border: Border.all(
                                color:
                                    context.primaryColor.withValues(alpha: 0.3),
                                width: AppColors.hairlineBorderWidth,
                              ),
                            ),
                            child: Icon(
                              Icons.mark_email_read_outlined,
                              color: context.primaryColor,
                              size: 44,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'E-POSTA DOĞRULAMA',
                      textAlign: TextAlign.center,
                      style: AppFonts.barlowCondensed(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                        color: context.textColor,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    AppCard(
                      radius: AppRadius.xl,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            widget.email,
                            textAlign: TextAlign.center,
                            style: AppFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: context.textColor,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'adresine bir doğrulama linki gönderdik. E-postanızdaki onay linkine tıkladıktan sonra aşağıdaki butona basarak doğrulama durumunu kontrol edin.',
                            textAlign: TextAlign.center,
                            style: AppFonts.nunito(
                              fontSize: 14,
                              color: context.mutedTextColor,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppButton(
                            label: 'DOĞRULAMAYI KONTROL ET',
                            isLoading: _yukleniyor,
                            isFullWidth: true,
                            onPressed:
                                _yukleniyor ? null : _dogrulamayiKontrolEt,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Divider(color: context.dividerColor, height: 1),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.xs,
                            children: [
                              Text(
                                _kalanSure > 0
                                    ? 'Tekrar göndermek için: $_kalanSure sn'
                                    : 'Link size ulaşmadı mı?',
                                style: AppFonts.nunito(
                                  color: context.mutedTextColor,
                                  fontSize: 13,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (_kalanSure == 0)
                                TextButton(
                                  onPressed:
                                      _yukleniyor ? null : _linkiYenidenGonder,
                                  style: TextButton.styleFrom(
                                    foregroundColor: context.primaryColor,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                    ),
                                  ),
                                  child: Text(
                                    'Yeniden Gönder',
                                    style: AppFonts.nunito(
                                      color: context.primaryColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
