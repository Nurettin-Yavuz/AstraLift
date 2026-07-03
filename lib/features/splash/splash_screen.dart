import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_fonts.dart';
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
  const AcilisEkrani({super.key});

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

  // Ana logo animasyon kontrolcüsü
  late AnimationController _logoKontrolcu;
  late Animation<double> _logoOlcek;
  late Animation<double> _logoOpaklik;

  // Metin animasyon kontrolcüleri
  late AnimationController _metinKontrolcu;
  late Animation<double> _markaOpaklik;
  late Animation<Offset> _markaKayma;
  late Animation<double> _sloganOpaklik;
  late Animation<Offset> _sloganKayma;

  // Parlama/Nabız animasyonu (sadece yükleme noktaları için)
  late AnimationController _parlamaKontrolcu;

  // Parıltı (shimmer) animasyonu
  late AnimationController _pariltiKontrolcu;

  // Parçacık (particle) sistemi
  late AnimationController _parcacikKontrolcu;
  late List<_Parcacik> _parcaciklar;

  @override
  void initState() {
    super.initState();

    // Parçacık sistemini başlat
    final rastgele = Random();
    _parcaciklar = List.generate(30, (index) {
      return _Parcacik(
        yatayKonum: rastgele.nextDouble(),
        dikeyKonum: rastgele.nextDouble(),
        hiz: 0.2 + rastgele.nextDouble() * 0.6,
        boyut: 1.0 + rastgele.nextDouble() * 2.5,
        opaklik: 0.1 + rastgele.nextDouble() * 0.4,
      );
    });

    // Parçacık animasyonu - sürekli tekrar eder
    _parcacikKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Logo giriş animasyonu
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
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    // Metin giriş animasyonu
    _metinKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _markaOpaklik = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _markaKayma = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _metinKontrolcu,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
          ),
        );

    _sloganOpaklik = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _metinKontrolcu,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    _sloganKayma = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _metinKontrolcu,
            curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
          ),
        );

    // Yükleme noktaları için nabız animasyonu
    _parlamaKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    // Gümüş parıltı efekti animasyonu
    _pariltiKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat();

    // Animasyon dizisini başlat
    _animasyonDizisiniBaslat();

    // Şifre sıfırlama ve e-posta doğrulama deep link callback'lerini dinle
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
          AppLogger.action('Splash', 'PASSWORD_RECOVERY eventi alındı → SifreSifirlama');
          _yonlendirmeTimer?.cancel();
          if (mounted) {
            Navigator.of(context).pushReplacement(
              PageRouteBuilder(
                pageBuilder: (ctx, anim, secAnim) => const SifreSifirlamaEkrani(),
                transitionsBuilder: (ctx, anim, secAnim, child) =>
                    FadeTransition(opacity: anim, child: child),
                transitionDuration: const Duration(milliseconds: 500),
              ),
            );
          }
        } else if (data.event == AuthChangeEvent.signedIn &&
            data.session != null) {
          // E-posta doğrulama linkine tıklanınca Supabase SIGNED_IN atar
          AppLogger.action('Splash', 'SIGNED_IN eventi → yönlendirme tetiklendi');
          _yonlendirmeTimer?.cancel();
          _yonlendir();
        }
      },
    );
  }

  void _animasyonDizisiniBaslat() {
    _logoTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        _logoKontrolcu.forward();
        _metinTimer = Timer(const Duration(milliseconds: 800), () {
          if (mounted) {
            _metinKontrolcu.forward();
            _yonlendirmeTimer = Timer(const Duration(milliseconds: 2500), () {
              _yonlendir();
            });
          }
        });
      }
    });
  }

  Future<void> _yonlendir() async {
    if (!mounted) return;
    AppLogger.action('Splash', 'Yönlendirme kontrolü başladı');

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
          AppLogger.warn('Splash', 'Kullanıcı yenileme hatası', e);
        }
        final updatedUser = AuthService().currentUser;
        final profile = await DatabaseService().getUserProfile(user.uid);
        if (profile != null) {
          final activeUser = updatedUser ?? user;
          if (activeUser.emailVerified && !profile.isEmailVerified) {
            await DatabaseService().verifyUserEmail(user.uid);
          }

          if (requiresEmailVerification(activeUser)) {
            hedefSayfa = EPostaDogrulamaEkrani(email: activeUser.email);
            hedefAdi = 'E-postaDoğrulama';
          } else if (profile.isProfileCompleted) {
            try {
              await NotificationService().requestPermissions();
              await NotificationService().refreshWorkoutNotifications(profile);
            } catch (e) {
              AppLogger.warn('Splash', 'Bildirim yenileme hatası', e);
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
    AppLogger.nav('Splash', '→ $hedefAdi');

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
    final ekranBoyutu = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Arka plandaki yüzen parçacıklar
          AnimatedBuilder(
            animation: _parcacikKontrolcu,
            builder: (context, child) {
              return CustomPaint(
                size: ekranBoyutu,
                painter: _ParcacikCizici(
                  parcaciklar: _parcaciklar,
                  ilerleme: _parcacikKontrolcu.value,
                  secondaryColor: context.secondaryColor,
                ),
              );
            },
          ),

          // Hafif statik dairesel gradyan arka plan
          Center(
            child: Container(
              width: ekranBoyutu.width * 0.9,
              height: ekranBoyutu.width * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.secondaryColor.withValues(alpha: 0.04),
                    context.primaryColor.withValues(alpha: 0.02),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),

          // Ana içerik
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo - Ölçeklenme ve Opaklık animasyonlu
                AnimatedBuilder(
                  animation: _logoKontrolcu,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _logoOpaklik.value,
                      child: Transform.scale(
                        scale: _logoOlcek.value,
                        child: Image.asset(
                          'assets/images/astralift_dumbbell.png',
                          width: ekranBoyutu.width * 0.65,
                          fit: BoxFit.contain,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 40),

                // Parıltı efektli marka ismi
                AnimatedBuilder(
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
                                (_pariltiKontrolcu.value - 0.1).clamp(0.0, 1.0),
                                _pariltiKontrolcu.value,
                                (_pariltiKontrolcu.value + 0.1).clamp(0.0, 1.0),
                                1.0,
                              ],
                            ).createShader(sinirlar);
                          },
                          child: Text(
                            'ASTRA LIFT',
                            style: AppFonts.barlowCondensed(
                              fontSize: 42,
                              fontWeight: FontWeight.w400,
                              color: Colors.white,
                              letterSpacing: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 8),

                // Dekoratif ince çizgi
                AnimatedBuilder(
                  animation: _metinKontrolcu,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _markaOpaklik.value,
                      child: Container(
                        width: 180 * _markaOpaklik.value,
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              context.secondaryColor.withValues(alpha: 0.6),
                              context.textColor38,
                              context.secondaryColor.withValues(alpha: 0.6),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // Latince slogan (Zorluklarla yıldızlara)
                AnimatedBuilder(
                  animation: _metinKontrolcu,
                  builder: (context, child) {
                    return SlideTransition(
                      position: _sloganKayma,
                      child: Opacity(
                        opacity: _sloganOpaklik.value,
                        child: Text(
                          'PER ASPERA AD ASTRA',
                          style: AppFonts.nunito(
                            fontSize: 15,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w300,
                            color: context.textColor38,
                            letterSpacing: 6,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Alt kısımdaki yükleme göstergesi
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _metinKontrolcu,
              builder: (context, child) {
                return Opacity(
                  opacity: _sloganOpaklik.value,
                  child: Column(
                    children: [
                      // Parlayan yükleme noktaları
                      AnimatedBuilder(
                        animation: _parlamaKontrolcu,
                        builder: (context, child) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(3, (index) {
                              final gecikme = index * 0.33;
                              final deger =
                                  ((_parlamaKontrolcu.value + gecikme) % 1.0);
                              final opaklik = (sin(deger * pi) * 0.7 + 0.3)
                                  .clamp(0.0, 1.0);
                              return Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: context.secondaryColor.withValues(alpha: opaklik),
                                  boxShadow: [
                                    BoxShadow(
                                      color: context.secondaryColor.withValues(alpha: opaklik * 0.5),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Parçacık veri sınıfı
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

// Parçacık çizici (CustomPainter)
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
    for (final parcacik in parcaciklar) {
      // Parçacıkların yukarı doğru hareket etmesini sağlar
      final mevcutY = (parcacik.dikeyKonum - ilerleme * parcacik.hiz) % 1.0;
      final duzeltilmisY = mevcutY < 0 ? mevcutY + 1.0 : mevcutY;

      final firca = Paint()
        ..color = secondaryColor.withValues(alpha: parcacik.opaklik * 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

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
  bool shouldRepaint(covariant _ParcacikCizici oldDelegate) => true;
}
