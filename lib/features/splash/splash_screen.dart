import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/auth_service.dart';
import '../../core/security/auth_helpers.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import '../onboarding/onboarding_screen.dart';
import '../home/home_screen.dart';
import '../auth/giris_ekrani.dart';
import '../auth/profil_tamamlama_ekrani.dart';
import '../auth/e_posta_dogrulama_ekrani.dart';
import '../auth/sifre_sifirlama_ekrani.dart';

class AcilisEkrani extends StatefulWidget {
  const AcilisEkrani({
    super.key,
    this.checkAuthOnInit = true,
  });

  final bool checkAuthOnInit;

  @override
  State<AcilisEkrani> createState() => _AcilisEkraniState();
}

class _AcilisEkraniState extends State<AcilisEkrani>
    with TickerProviderStateMixin, ScreenLogger {
  @override
  String get screenTag => 'Splash';

  Timer? _logoTimer;
  Timer? _metinTimer;
  Timer? _yonlendirmeTimer;
  StreamSubscription<AuthState>? _authSubscription;

  late AnimationController _logoKontrolcu;
  late Animation<double> _logoOlcek;
  late Animation<double> _logoOpaklik;

  late AnimationController _metinKontrolcu;
  late Animation<double> _markaOpaklik;
  late Animation<Offset> _markaKayma;
  late Animation<double> _sloganOpaklik;
  late Animation<Offset> _sloganKayma;

  late AnimationController _parlamaKontrolcu;
  late AnimationController _pariltiKontrolcu;
  late AnimationController _parcacikKontrolcu;
  late List<_Parcacik> _parcaciklar;

  @override
  void initState() {
    super.initState();

    final rastgele = Random(42);
    _parcaciklar = List.generate(28, (index) {
      return _Parcacik(
        yatayKonum: rastgele.nextDouble(),
        dikeyKonum: rastgele.nextDouble(),
        hiz: 0.2 + rastgele.nextDouble() * 0.6,
        boyut: 1.0 + rastgele.nextDouble() * 2.2,
        opaklik: 0.1 + rastgele.nextDouble() * 0.35,
      );
    });

    _parcacikKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    _logoKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoOlcek = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _logoKontrolcu, curve: Curves.elasticOut),
    );

    _logoOpaklik = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoKontrolcu,
        curve: const Interval(0.0, 0.5, curve: AppDurations.enterCurve),
      ),
    );

    _metinKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _markaOpaklik = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.0, 0.6, curve: AppDurations.enterCurve),
      ),
    );

    _markaKayma = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.0, 0.6, curve: AppDurations.enterCurve),
      ),
    );

    _sloganOpaklik = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.4, 1.0, curve: AppDurations.enterCurve),
      ),
    );

    _sloganKayma = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.4, 1.0, curve: AppDurations.enterCurve),
      ),
    );

    _parlamaKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _pariltiKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    if (widget.checkAuthOnInit) {
      _animasyonDizisiniBaslat();
      _authSubscription =
          Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          AppLogger.action(
            'Splash',
            'PASSWORD_RECOVERY eventi alindi -> SifreSifirlama',
          );
          _yonlendirmeTimer?.cancel();
          if (mounted) {
            Navigator.of(context).pushReplacement(
              PageRouteBuilder(
                pageBuilder: (ctx, anim, secAnim) =>
                    const SifreSifirlamaEkrani(),
                transitionsBuilder: (ctx, anim, secAnim, child) =>
                    FadeTransition(opacity: anim, child: child),
                transitionDuration: AppDurations.slow,
              ),
            );
          }
        } else if (data.event == AuthChangeEvent.signedIn &&
            data.session != null) {
          AppLogger.action(
            'Splash',
            'SIGNED_IN eventi -> yonlendirme tetiklendi',
          );
          _yonlendirmeTimer?.cancel();
          _yonlendir();
        }
      });
    } else {
      _logoKontrolcu.forward();
      _metinKontrolcu.forward();
    }
  }

  void _animasyonDizisiniBaslat() {
    _logoTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _logoKontrolcu.forward();
      _metinTimer = Timer(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        _metinKontrolcu.forward();
        _yonlendirmeTimer = Timer(const Duration(milliseconds: 2500), () {
          _yonlendir();
        });
      });
    });
  }

  Future<void> _yonlendir() async {
    if (!mounted) return;
    AppLogger.action('Splash', 'Yonlendirme kontrolu basladi');

    final prefs = await SharedPreferences.getInstance();
    final onboardingGoruldu = prefs.getBool('onboarding_goruldu') ?? false;

    if (!mounted) return;

    final Widget hedefSayfa;
    String hedefAdi;
    if (!onboardingGoruldu) {
      hedefSayfa = const OnboardingEkrani();
      hedefAdi = 'Onboarding';
    } else {
      final user = AuthService().currentUser;
      if (user != null) {
        AppLogger.info('Splash', 'Oturum bulundu: ${user.uid}');
        try {
          await user.reload();
        } catch (e) {
          AppLogger.warn('Splash', 'Kullanici yenileme hatasi', e);
        }
        if (!mounted) return;
        final updatedUser = AuthService().currentUser;
        final profile = await DatabaseService().getUserProfile(user.uid);
        if (!mounted) return;
        if (profile != null) {
          final activeUser = updatedUser ?? user;
          if (activeUser.emailVerified && !profile.isEmailVerified) {
            await DatabaseService().verifyUserEmail(user.uid);
            if (!mounted) return;
          }

          if (requiresEmailVerification(activeUser)) {
            hedefSayfa = EPostaDogrulamaEkrani(email: activeUser.email);
            hedefAdi = 'E-postaDogrulama';
          } else if (profile.isProfileCompleted) {
            try {
              await NotificationService().requestPermissions();
              await NotificationService().refreshWorkoutNotifications(profile);
            } catch (e) {
              AppLogger.warn('Splash', 'Bildirim yenileme hatasi', e);
            }
            hedefSayfa = const AnaEkran();
            hedefAdi = 'AnaEkran';
          } else {
            hedefSayfa = const ProfilTamamlamaEkrani();
            hedefAdi = 'ProfilTamamlama';
          }
        } else {
          hedefSayfa = const GirisEkrani();
          hedefAdi = 'Giris (profil yok)';
        }
      } else {
        hedefSayfa = const GirisEkrani();
        hedefAdi = 'Giris (oturum yok)';
      }
    }

    if (!mounted) return;
    AppLogger.nav('Splash', '-> $hedefAdi');

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, anim, secAnim) => hedefSayfa,
        transitionsBuilder: (ctx, anim, secAnim, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _logoTimer?.cancel();
    _metinTimer?.cancel();
    _yonlendirmeTimer?.cancel();
    _authSubscription?.cancel();
    _logoKontrolcu.dispose();
    _metinKontrolcu.dispose();
    _parlamaKontrolcu.dispose();
    _pariltiKontrolcu.dispose();
    _parcacikKontrolcu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;
          final double height = constraints.maxHeight;
          final double logoWidth = (width * 0.58).clamp(140.0, min(260.0, height * 0.34));
          final double haloSize = (width * 0.88).clamp(220.0, 440.0);

          return Stack(
            children: [
              // Parcacik arka plan katmani (120 FPS RepaintBoundary)
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _parcacikKontrolcu,
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size(width, height),
                        painter: _ParcacikCizici(
                          parcaciklar: _parcaciklar,
                          ilerleme: _parcacikKontrolcu.value,
                          secondaryColor: context.secondaryColor,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Hafif statik dairesel hale
              Center(
                child: Container(
                  width: haloSize,
                  height: haloSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        context.secondaryColor.withValues(alpha: 0.05),
                        context.primaryColor.withValues(alpha: 0.02),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),

              // Ana icerik ve alt gosterge
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: AppSpacing.screenHorizontal,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: _logoKontrolcu,
                                  builder: (context, child) {
                                    return Opacity(
                                      opacity: _logoOpaklik.value,
                                      child: Transform.scale(
                                        scale: _logoOlcek.value,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Image.asset(
                                    'assets/images/astralift_dumbbell.png',
                                    width: logoWidth,
                                    fit: BoxFit.contain,
                                    errorBuilder: (ctx, error, stack) => Icon(
                                      Icons.fitness_center_rounded,
                                      size: logoWidth * 0.45,
                                      color: context.primaryColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              RepaintBoundary(
                                child: AnimatedBuilder(
                                  animation: Listenable.merge([
                                    _metinKontrolcu,
                                    _pariltiKontrolcu,
                                  ]),
                                  builder: (context, child) {
                                    return SlideTransition(
                                      position: _markaKayma,
                                      child: Opacity(
                                        opacity: _markaOpaklik.value,
                                        child: ShaderMask(
                                          shaderCallback: (sinirlar) {
                                            return LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                context.textColor38,
                                                context.textColor24,
                                                context.textColor,
                                                context.textColor24,
                                                context.textColor38,
                                              ],
                                              stops: [
                                                0.0,
                                                (_pariltiKontrolcu.value - 0.1)
                                                    .clamp(0.0, 1.0),
                                                _pariltiKontrolcu.value,
                                                (_pariltiKontrolcu.value + 0.1)
                                                    .clamp(0.0, 1.0),
                                                1.0,
                                              ],
                                            ).createShader(sinirlar);
                                          },
                                          child: Text(
                                            'ASTRA LIFT',
                                            textAlign: TextAlign.center,
                                            style: AppFonts.barlowCondensed(
                                              fontSize: 40,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white,
                                              letterSpacing: 10,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              AnimatedBuilder(
                                animation: _metinKontrolcu,
                                builder: (context, child) {
                                  return Opacity(
                                    opacity: _markaOpaklik.value,
                                    child: Container(
                                      width: 168 * _markaOpaklik.value,
                                      height: AppColors.hairlineBorderWidth,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Colors.transparent,
                                            context.secondaryColor
                                                .withValues(alpha: 0.55),
                                            context.textColor38,
                                            context.secondaryColor
                                                .withValues(alpha: 0.55),
                                            Colors.transparent,
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AnimatedBuilder(
                                animation: _metinKontrolcu,
                                builder: (context, child) {
                                  return SlideTransition(
                                    position: _sloganKayma,
                                    child: Opacity(
                                      opacity: _sloganOpaklik.value,
                                      child: Text(
                                        'PER ASPERA AD ASTRA',
                                        textAlign: TextAlign.center,
                                        style: AppFonts.nunito(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: context.mutedTextColor,
                                          letterSpacing: 4.5,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: Listenable.merge([
                            _metinKontrolcu,
                            _parlamaKontrolcu,
                          ]),
                          builder: (context, child) {
                            return Opacity(
                              opacity: _sloganOpaklik.value,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (index) {
                                  final gecikme = index * 0.33;
                                  final deger =
                                      ((_parlamaKontrolcu.value + gecikme) %
                                          1.0);
                                  final opaklik =
                                      (sin(deger * pi) * 0.7 + 0.3).clamp(
                                        0.0,
                                        1.0,
                                      );
                                  return Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xs,
                                    ),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      borderRadius: AppRadius.pillBorder,
                                      color: context.secondaryColor
                                          .withValues(alpha: opaklik),
                                    ),
                                  );
                                }),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Parcacik {
  double yatayKonum;
  double dikeyKonum;
  final double hiz;
  final double boyut;
  final double opaklik;

  _Parcacik({
    required this.yatayKonum,
    required this.dikeyKonum,
    required this.hiz,
    required this.boyut,
    required this.opaklik,
  });
}

class _ParcacikCizici extends CustomPainter {
  final List<_Parcacik> parcaciklar;
  final double ilerleme;
  final Color secondaryColor;

  _ParcacikCizici({
    required this.parcaciklar,
    required this.ilerleme,
    required this.secondaryColor,
  });

  @override
  void paint(Canvas tuval, Size boyutlar) {
    final firca = Paint();
    for (final parcacik in parcaciklar) {
      final mevcutY = (parcacik.dikeyKonum - ilerleme * parcacik.hiz) % 1.0;
      final duzeltilmisY = mevcutY < 0 ? mevcutY + 1.0 : mevcutY;

      firca.color = secondaryColor.withValues(alpha: parcacik.opaklik * 0.45);
      tuval.drawCircle(
        Offset(
          parcacik.yatayKonum * boyutlar.width,
          duzeltilmisY * boyutlar.height,
        ),
        parcacik.boyut,
        firca,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParcacikCizici oldDelegate) {
    return oldDelegate.ilerleme != ilerleme ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}
