import 'dart:math';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../auth/giris_ekrani.dart';
import '../auth/profil_tamamlama_ekrani.dart';

class OnboardingEkrani extends StatefulWidget {
  const OnboardingEkrani({super.key});

  @override
  State<OnboardingEkrani> createState() => _OnboardingEkraniState();
}

class _OnboardingEkraniState extends State<OnboardingEkrani>
    with TickerProviderStateMixin, ScreenLogger {
  @override
  String get screenTag => 'Onboarding';

  final PageController _sayfaKontrolcu = PageController();
  int _mevcutSayfa = 0;

  late AnimationController _parcacikKontrolcu;
  late AnimationController _parlamaKontrolcu;
  late List<_Parcacik> _parcaciklar;

  final List<_OnboardingSayfasi> _sayfalar = [
    _OnboardingSayfasi(
      baslik: 'Sadece Bir Gym Değil,\nBir Arena.',
      aciklama:
          'Astra Lift, her kaldırışın bir değerinin olduğu, disiplinin rütbeyle ödüllendirildiği profesyonel bir ekosistemdir.',
      renk: const Color(0xFF42A5F5),
      ciziciTipi: _CiziciTipi.dambil,
    ),
    _OnboardingSayfasi(
      baslik: 'Zorluklardan Yıldızlara.',
      aciklama:
          'Hedefimiz, her sporcunun emeğini \'Verified\' (Onaylı) hale getirerek, yerel rekabeti global bir rütbe sistemine taşımak.',
      renk: const Color(0xFFAB47BC),
      ciziciTipi: _CiziciTipi.yildiz,
    ),
    _OnboardingSayfasi(
      baslik: 'Gerçek Güç, Gerçek Kanıt.',
      aciklama:
          'Bastığın her kilo, salon sahibi tarafından onaylanır veya videolu şekilde onaylanır. Sahte rekorlara yer yok, sadece gerçek güç konuşur.',
      renk: const Color(0xFF66BB6A),
      ciziciTipi: _CiziciTipi.onay,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final rastgele = Random();
    _parcaciklar = List.generate(20, (i) {
      return _Parcacik(
        x: rastgele.nextDouble(),
        y: rastgele.nextDouble(),
        hiz: 0.2 + rastgele.nextDouble() * 0.5,
        boyut: 1.0 + rastgele.nextDouble() * 2.0,
        opaklik: 0.1 + rastgele.nextDouble() * 0.3,
      );
    });
    _parcacikKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    _parlamaKontrolcu = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _sayfaKontrolcu.dispose();
    _parcacikKontrolcu.dispose();
    _parlamaKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _onboardingTamamla() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_goruldu', true);
    if (!mounted) return;

    // Kullanıcı giriş yapmış mı kontrol et
    final user = AuthService().currentUser;
    final Widget hedefSayfa;

    if (user == null) {
      // Giriş yapmamış → giriş ekranına
      hedefSayfa = const GirisEkrani();
    } else {
      // Giriş yapmış → profil tamamlanıp tamamlanmadığına bak
      final profile = await DatabaseService().getUserProfile(user.uid);
      if (profile != null && profile.isProfileCompleted) {
        try {
          await NotificationService().requestPermissions();
          await NotificationService().refreshWorkoutNotifications(profile);
        } catch (e) {
          AppLogger.warn('Onboarding', 'Bildirim kurulum hatası', e);
        }
        hedefSayfa = const AnaEkran();
      } else {
        hedefSayfa = const ProfilTamamlamaEkrani();
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, anim, secAnim) => hedefSayfa,
        transitionsBuilder: (ctx, anim, secAnim, child) {
          return FadeTransition(opacity: anim, child: child);
        },
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boyut = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Parçacıklar
          AnimatedBuilder(
            animation: _parcacikKontrolcu,
            builder: (ctx, _) {
              return CustomPaint(
                size: boyut,
                painter: _ArkaPlanParcacikCizici(
                  parcaciklar: _parcaciklar,
                  ilerleme: _parcacikKontrolcu.value,
                  renk: _sayfalar[_mevcutSayfa].renk,
                ),
              );
            },
          ),

          // Sayfa görünümü
          PageView.builder(
            controller: _sayfaKontrolcu,
            itemCount: _sayfalar.length,
            onPageChanged: (i) => setState(() => _mevcutSayfa = i),
            itemBuilder: (ctx, i) {
              final sayfa = _sayfalar[i];
              return _sayfaIcerigi(sayfa, boyut);
            },
          ),

          // Üst sağ atla butonu
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 16,
            child: TextButton(
              onPressed: _onboardingTamamla,
              child: Text(
                'Atla',
                style: AppFonts.nunito(
                  color: context.textColor54,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),

          // Alt kısım: göstergeler ve buton
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // Sayfa göstergeleri
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_sayfalar.length, (i) {
                    final aktif = i == _mevcutSayfa;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: aktif ? 28 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: aktif
                            ? _sayfalar[_mevcutSayfa].renk
                            : context.textColor24,
                        boxShadow: aktif
                            ? [
                                BoxShadow(
                                  color: _sayfalar[_mevcutSayfa]
                                      .renk
                                      .withValues(alpha: 0.5),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 32),
                // İleri / Başla butonu
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: AnimatedBuilder(
                    animation: _parlamaKontrolcu,
                    builder: (ctx, _) {
                      final renk = _sayfalar[_mevcutSayfa].renk;
                      return GestureDetector(
                        onTap: () {
                          if (_mevcutSayfa < _sayfalar.length - 1) {
                            _sayfaKontrolcu.nextPage(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                            );
                          } else {
                            _onboardingTamamla();
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: renk,
                            boxShadow: [
                              BoxShadow(
                                color: renk.withValues(
                                    alpha:
                                        0.3 + _parlamaKontrolcu.value * 0.2),
                                blurRadius: 16,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _mevcutSayfa < _sayfalar.length - 1
                                  ? 'Devam Et'
                                  : 'Başlayalım',
                              style: AppFonts.nunito(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sayfaIcerigi(_OnboardingSayfasi sayfa, Size boyut) {
    // Determine a safe size for the illustration that adapts to screen size
    final double illuWidth = (boyut.width * 0.65).clamp(120.0, min(280.0, boyut.height * 0.35));
    final double illuHeight = illuWidth;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 60), // Clear space for top elements
            // İllüstrasyon
            SizedBox(
              width: illuWidth,
              height: illuHeight,
              child: AnimatedBuilder(
                animation: _parlamaKontrolcu,
                builder: (ctx, _) {
                  return CustomPaint(
                    painter: _OnboardingCizici(
                      tip: sayfa.ciziciTipi,
                      renk: sayfa.renk,
                      parlama: _parlamaKontrolcu.value,
                      cardColor: context.cardColor,
                      textColor: context.textColor,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            // Başlık
            Text(
              sayfa.baslik,
              textAlign: TextAlign.center,
              style: AppFonts.barlowCondensed(
                fontSize: 32,
                color: context.textColor,
                letterSpacing: 2,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            // Dekoratif çizgi
            Container(
              width: 60,
              height: 2,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1),
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    sayfa.renk,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Açıklama
            Text(
              sayfa.aciklama,
              textAlign: TextAlign.center,
              style: AppFonts.nunito(
                fontSize: 14,
                color: context.textColor60,
                height: 1.6,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 160), // Clear space for bottom indicators & button
          ],
        ),
      ),
    );
  }
}

// --- Veri modelleri ---

enum _CiziciTipi { dambil, yildiz, onay }

class _OnboardingSayfasi {
  final String baslik;
  final String aciklama;
  final Color renk;
  final _CiziciTipi ciziciTipi;

  _OnboardingSayfasi({
    required this.baslik,
    required this.aciklama,
    required this.renk,
    required this.ciziciTipi,
  });
}

class _Parcacik {
  double x, y;
  final double hiz, boyut, opaklik;
  _Parcacik({
    required this.x,
    required this.y,
    required this.hiz,
    required this.boyut,
    required this.opaklik,
  });
}

// --- CustomPainter: Arka plan parçacıkları ---

class _ArkaPlanParcacikCizici extends CustomPainter {
  final List<_Parcacik> parcaciklar;
  final double ilerleme;
  final Color renk;

  _ArkaPlanParcacikCizici({
    required this.parcaciklar,
    required this.ilerleme,
    required this.renk,
  });

  @override
  void paint(Canvas c, Size s) {
    for (final p in parcaciklar) {
      final y = (p.y - ilerleme * p.hiz) % 1.0;
      final firca = Paint()
        ..color = renk.withValues(alpha: p.opaklik * 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      c.drawCircle(Offset(p.x * s.width, y * s.height), p.boyut, firca);
    }
  }

  @override
  bool shouldRepaint(covariant _ArkaPlanParcacikCizici old) => true;
}

// --- CustomPainter: Onboarding illüstrasyonları ---

class _OnboardingCizici extends CustomPainter {
  final _CiziciTipi tip;
  final Color renk;
  final double parlama;
  final Color cardColor;
  final Color textColor;

  _OnboardingCizici({
    required this.tip,
    required this.renk,
    required this.parlama,
    required this.cardColor,
    required this.textColor,
  });

  @override
  void paint(Canvas c, Size s) {
    final merkez = Offset(s.width / 2, s.height / 2);
    final r = s.width / 2;

    // Ortak arka plan halesi
    c.drawCircle(
      merkez,
      r * (0.7 + parlama * 0.05),
      Paint()
        ..color = renk.withValues(alpha: 0.05 + parlama * 0.03)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.4),
    );
    // İkinci hale
    c.drawCircle(
      merkez,
      r * 0.45,
      Paint()
        ..color = renk.withValues(alpha: 0.08)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.2),
    );

    switch (tip) {
      case _CiziciTipi.dambil:
        _dambilCiz(c, s, merkez, r);
        break;
      case _CiziciTipi.yildiz:
        _yildizCiz(c, s, merkez, r);
        break;
      case _CiziciTipi.onay:
        _onayCiz(c, s, merkez, r);
        break;
    }
  }

  void _dambilCiz(Canvas c, Size s, Offset m, double r) {
    final cubuFirca = Paint()
      ..color = renk.withValues(alpha: 0.9)
      ..strokeWidth = r * 0.06
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Çubuk
    c.drawLine(
      Offset(m.dx - r * 0.45, m.dy),
      Offset(m.dx + r * 0.45, m.dy),
      cubuFirca..strokeWidth = r * 0.05,
    );

    // Sol ağırlıklar
    for (int i = 0; i < 2; i++) {
      final ofset = r * (0.35 + i * 0.1);
      final yukseklik = r * (0.35 + i * 0.1);
      final genislik = r * 0.07;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(m.dx - ofset, m.dy),
          width: genislik,
          height: yukseklik,
        ),
        Radius.circular(r * 0.02),
      );
      c.drawRRect(
        rect,
        Paint()
          ..color = renk.withValues(alpha: 0.8 - i * 0.15)
          ..style = PaintingStyle.fill,
      );
      c.drawRRect(
        rect,
        Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Sağ ağırlıklar
    for (int i = 0; i < 2; i++) {
      final ofset = r * (0.35 + i * 0.1);
      final yukseklik = r * (0.35 + i * 0.1);
      final genislik = r * 0.07;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(m.dx + ofset, m.dy),
          width: genislik,
          height: yukseklik,
        ),
        Radius.circular(r * 0.02),
      );
      c.drawRRect(
        rect,
        Paint()
          ..color = renk.withValues(alpha: 0.8 - i * 0.15)
          ..style = PaintingStyle.fill,
      );
      c.drawRRect(
        rect,
        Paint()
          ..color = renk
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Parlama efekti
    c.drawCircle(
      m,
      r * (0.15 + parlama * 0.08),
      Paint()
        ..color = renk.withValues(alpha: 0.1 + parlama * 0.08)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.15),
    );

    // Altıgen rütbe simgesi
    _altigenCiz(c, Offset(m.dx, m.dy - r * 0.55), r * 0.15, renk);
  }

  void _yildizCiz(Canvas c, Size s, Offset m, double r) {
    // Yükselen grafik çizgileri
    final noktalar = [
      Offset(m.dx - r * 0.5, m.dy + r * 0.3),
      Offset(m.dx - r * 0.25, m.dy + r * 0.15),
      Offset(m.dx, m.dy - r * 0.05),
      Offset(m.dx + r * 0.2, m.dy - r * 0.2),
      Offset(m.dx + r * 0.45, m.dy - r * 0.45),
    ];

    // Gradyan alan
    final alanYolu = Path()
      ..moveTo(noktalar.first.dx, m.dy + r * 0.4);
    for (final n in noktalar) {
      alanYolu.lineTo(n.dx, n.dy);
    }
    alanYolu.lineTo(noktalar.last.dx, m.dy + r * 0.4);
    alanYolu.close();

    c.drawPath(
      alanYolu,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            renk.withValues(alpha: 0.25),
            renk.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromCenter(center: m, width: r * 2, height: r * 2)),
    );

    // Çizgi
    final cizgiYolu = Path()..moveTo(noktalar.first.dx, noktalar.first.dy);
    for (int i = 1; i < noktalar.length; i++) {
      cizgiYolu.lineTo(noktalar[i].dx, noktalar[i].dy);
    }
    c.drawPath(
      cizgiYolu,
      Paint()
        ..color = renk
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Noktalar
    for (final n in noktalar) {
      c.drawCircle(n, 4, Paint()..color = renk);
      c.drawCircle(
        n,
        6,
        Paint()
          ..color = renk.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Elmas rütbe logosu (tepede)
    _elmasCiz(c, Offset(m.dx + r * 0.45, m.dy - r * 0.45), r * 0.18, renk);

    // Parlayan yıldızlar
    for (int i = 0; i < 5; i++) {
      final aci = (i * 72 + parlama * 60) * pi / 180;
      final uzaklik = r * (0.5 + parlama * 0.05);
      final pos = Offset(
        m.dx + cos(aci) * uzaklik * 0.7,
        m.dy - r * 0.3 + sin(aci) * uzaklik * 0.4,
      );
      _minikYildizCiz(c, pos, r * 0.03, renk.withValues(alpha: 0.4 + parlama * 0.3));
    }
  }

  void _onayCiz(Canvas c, Size s, Offset m, double r) {
    // Telefon çerçevesi
    final telefonRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: m, width: r * 0.7, height: r * 1.2),
      Radius.circular(r * 0.08),
    );
    c.drawRRect(
      telefonRect,
      Paint()
        ..color = cardColor
        ..style = PaintingStyle.fill,
    );
    c.drawRRect(
      telefonRect,
      Paint()
        ..color = renk.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Ekran
    final ekranRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: m, width: r * 0.58, height: r * 1.0),
      Radius.circular(r * 0.04),
    );
    c.drawRRect(
      ekranRect,
      Paint()..color = cardColor.withValues(alpha: 0.5),
    );

    // Onay dairesi
    final onayMerkez = Offset(m.dx, m.dy - r * 0.1);
    final onayR = r * 0.18;

    // Dış hale
    c.drawCircle(
      onayMerkez,
      onayR * (1.3 + parlama * 0.15),
      Paint()
        ..color = renk.withValues(alpha: 0.1 + parlama * 0.08)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, onayR * 0.5),
    );

    // Daire
    c.drawCircle(
      onayMerkez,
      onayR,
      Paint()..color = renk.withValues(alpha: 0.2),
    );
    c.drawCircle(
      onayMerkez,
      onayR,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Onay işareti
    final tikYolu = Path()
      ..moveTo(onayMerkez.dx - onayR * 0.4, onayMerkez.dy)
      ..lineTo(onayMerkez.dx - onayR * 0.1, onayMerkez.dy + onayR * 0.35)
      ..lineTo(onayMerkez.dx + onayR * 0.4, onayMerkez.dy - onayR * 0.25);
    c.drawPath(
      tikYolu,
      Paint()
        ..color = renk
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // "Onaylandı" yazı çizgileri
    final yaziY = m.dy + r * 0.2;
    for (int i = 0; i < 3; i++) {
      final genislik = r * (0.35 - i * 0.08);
      c.drawLine(
        Offset(m.dx - genislik / 2, yaziY + i * r * 0.08),
        Offset(m.dx + genislik / 2, yaziY + i * r * 0.08),
        Paint()
          ..color = textColor.withValues(alpha: 0.15 - i * 0.03)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _altigenCiz(Canvas c, Offset merkez, double r, Color renk) {
    final yol = Path();
    for (int i = 0; i < 6; i++) {
      final aci = (i * 60 - 90) * pi / 180;
      final nokta = Offset(merkez.dx + cos(aci) * r, merkez.dy + sin(aci) * r);
      if (i == 0) {
        yol.moveTo(nokta.dx, nokta.dy);
      } else {
        yol.lineTo(nokta.dx, nokta.dy);
      }
    }
    yol.close();
    c.drawPath(yol, Paint()..color = renk.withValues(alpha: 0.15));
    c.drawPath(
      yol,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // İçine yıldız
    _minikYildizCiz(c, merkez, r * 0.4, renk);
  }

  void _elmasCiz(Canvas c, Offset m, double r, Color renk) {
    final yol = Path()
      ..moveTo(m.dx, m.dy - r)
      ..lineTo(m.dx + r * 0.7, m.dy - r * 0.2)
      ..lineTo(m.dx + r * 0.5, m.dy + r * 0.8)
      ..lineTo(m.dx - r * 0.5, m.dy + r * 0.8)
      ..lineTo(m.dx - r * 0.7, m.dy - r * 0.2)
      ..close();
    c.drawPath(yol, Paint()..color = renk.withValues(alpha: 0.2));
    c.drawPath(
      yol,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Parlama
    c.drawCircle(
      m,
      r * (0.4 + parlama * 0.15),
      Paint()
        ..color = renk.withValues(alpha: 0.15 + parlama * 0.1)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.4),
    );
  }

  void _minikYildizCiz(Canvas c, Offset m, double r, Color renk) {
    final yol = Path();
    for (int i = 0; i < 4; i++) {
      final aci = (i * 90) * pi / 180;
      yol.moveTo(m.dx, m.dy);
      yol.lineTo(m.dx + cos(aci) * r, m.dy + sin(aci) * r);
    }
    c.drawPath(
      yol,
      Paint()
        ..color = renk
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OnboardingCizici old) => true;
}
