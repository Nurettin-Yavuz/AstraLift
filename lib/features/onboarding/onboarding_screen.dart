import 'dart:math';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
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

  final List<_OnboardingSayfasi> _sayfalar = const [
    _OnboardingSayfasi(
      etiket: 'ARENA EKOSİSTEMİ',
      baslik: 'Sadece Bir Gym Değil,\nBir Arena.',
      aciklama:
          'Astra Lift, her kaldırışın bir değerinin olduğu, disiplinin rütbeyle ödüllendirildiği profesyonel bir ekosistemdir.',
      ciziciTipi: _CiziciTipi.dambil,
    ),
    _OnboardingSayfasi(
      etiket: 'RÜTBE VE İLERLEME',
      baslik: 'Zorluklardan Yıldızlara.',
      aciklama:
          'Kaldırdığın her ağırlıkla sınırlarını zorla, rütbeni yükselt ve arenadaki yerini al. Zirveye giden yol disiplinden geçer.',
      ciziciTipi: _CiziciTipi.yildiz,
    ),
    _OnboardingSayfasi(
      etiket: 'GERÇEK GÜÇ',
      baslik: 'Gelişimini ve Gücünü İzle.',
      aciklama:
          'Kişisel rekorlarını (PR) takip et ve hedeflerine güvenle ulaş. Sahte rekorlara yer yok, sadece senin emeğin ve gerçek gücün konuşur.',
      ciziciTipi: _CiziciTipi.onay,
    ),
  ];

  Color _sayfaRengi(BuildContext context, _CiziciTipi tip) {
    switch (tip) {
      case _CiziciTipi.dambil:
        return context.secondaryColor;
      case _CiziciTipi.yildiz:
        return context.primaryColor;
      case _CiziciTipi.onay:
        return context.successColor;
    }
  }

  @override
  void initState() {
    super.initState();
    final rastgele = Random(17);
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

    final user = AuthService().currentUser;
    final Widget hedefSayfa;

    if (user == null) {
      hedefSayfa = const GirisEkrani();
    } else {
      final profile = await DatabaseService().getUserProfile(user.uid);
      if (!mounted) return;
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
    final activeSayfa = _sayfalar[_mevcutSayfa];
    final activeColor = _sayfaRengi(context, activeSayfa.ciziciTipi);

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              // Parcacik arka plan katmani (120 FPS RepaintBoundary)
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _parcacikKontrolcu,
                    builder: (ctx, _) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: _ArkaPlanParcacikCizici(
                          parcaciklar: _parcaciklar,
                          ilerleme: _parcacikKontrolcu.value,
                          renk: activeColor,
                        ),
                      );
                    },
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    // Ust bar: adim sayaci ve atla butonu
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '0${_mevcutSayfa + 1} / 0${_sayfalar.length}',
                            style: AppFonts.nunito(
                              color: context.mutedTextColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          AppButton(
                            label: 'Atla',
                            variant: AppButtonVariant.ghost,
                            minHeight: 40,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            onPressed: _onboardingTamamla,
                          ),
                        ],
                      ),
                    ),

                    // Sayfa gorunumu (esnek alan)
                    Expanded(
                      child: PageView.builder(
                        controller: _sayfaKontrolcu,
                        itemCount: _sayfalar.length,
                        onPageChanged: (i) => setState(() => _mevcutSayfa = i),
                        itemBuilder: (ctx, i) {
                          final sayfa = _sayfalar[i];
                          return _sayfaIcerigi(
                            sayfa,
                            _sayfaRengi(context, sayfa.ciziciTipi),
                          );
                        },
                      ),
                    ),

                    // Alt kontrol alani: sayfa gostergeleri ve aksiyon butonu
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.md,
                        AppSpacing.xl,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_sayfalar.length, (i) {
                              final aktif = i == _mevcutSayfa;
                              return AnimatedContainer(
                                duration: AppDurations.normal,
                                curve: AppDurations.standardCurve,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                ),
                                width: aktif ? 28 : 8,
                                height: 6,
                                decoration: BoxDecoration(
                                  borderRadius: AppRadius.pillBorder,
                                  color: aktif
                                      ? activeColor
                                      : context.surfaceBorderColor,
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppButton(
                            label: _mevcutSayfa < _sayfalar.length - 1
                                ? 'Devam Et'
                                : 'Başlayalım',
                            isFullWidth: true,
                            minHeight: 52,
                            radius: AppRadius.lg,
                            icon: _mevcutSayfa < _sayfalar.length - 1
                                ? Icons.arrow_forward_rounded
                                : Icons.check_rounded,
                            onPressed: () {
                              if (_mevcutSayfa < _sayfalar.length - 1) {
                                _sayfaKontrolcu.nextPage(
                                  duration: AppDurations.slow,
                                  curve: AppDurations.standardCurve,
                                );
                              } else {
                                _onboardingTamamla();
                              }
                            },
                          ),
                        ],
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

  Widget _sayfaIcerigi(_OnboardingSayfasi sayfa, Color renk) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double illuSize = (constraints.maxWidth * 0.56).clamp(
          110.0,
          min(240.0, constraints.maxHeight * 0.42),
        );

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: max(0.0, constraints.maxHeight - AppSpacing.lg),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RepaintBoundary(
                  child: SizedBox(
                    width: illuSize,
                    height: illuSize,
                    child: AnimatedBuilder(
                      animation: _parlamaKontrolcu,
                      builder: (ctx, _) {
                        return CustomPaint(
                          painter: _OnboardingCizici(
                            tip: sayfa.ciziciTipi,
                            renk: renk,
                            parlama: _parlamaKontrolcu.value,
                            cardColor: context.cardColor,
                            textColor: context.textColor,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppCard(
                  radius: AppRadius.xl,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  borderColor: renk.withValues(alpha: 0.25),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: renk,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            sayfa.etiket,
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: renk,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        sayfa.baslik,
                        textAlign: TextAlign.center,
                        style: AppFonts.barlowCondensed(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: context.textColor,
                          letterSpacing: -0.2,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(color: context.dividerColor, height: 1),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        sayfa.aciklama,
                        textAlign: TextAlign.center,
                        style: AppFonts.nunito(
                          fontSize: 14,
                          color: context.mutedTextColor,
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _CiziciTipi { dambil, yildiz, onay }

class _OnboardingSayfasi {
  final String etiket;
  final String baslik;
  final String aciklama;
  final _CiziciTipi ciziciTipi;

  const _OnboardingSayfasi({
    required this.etiket,
    required this.baslik,
    required this.aciklama,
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
    final firca = Paint();
    for (final p in parcaciklar) {
      final y = (p.y - ilerleme * p.hiz) % 1.0;
      final duzeltilmisY = y < 0 ? y + 1.0 : y;
      firca.color = renk.withValues(alpha: p.opaklik * 0.4);
      c.drawCircle(Offset(p.x * s.width, duzeltilmisY * s.height), p.boyut, firca);
    }
  }

  @override
  bool shouldRepaint(covariant _ArkaPlanParcacikCizici old) {
    return old.ilerleme != ilerleme || old.renk != renk;
  }
}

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

    c.drawCircle(
      merkez,
      r * (0.72 + parlama * 0.04),
      Paint()..color = renk.withValues(alpha: 0.06 + parlama * 0.03),
    );
    c.drawCircle(
      merkez,
      r * 0.46,
      Paint()..color = renk.withValues(alpha: 0.08),
    );

    switch (tip) {
      case _CiziciTipi.dambil:
        _dambilCiz(c, s, merkez, r);
      case _CiziciTipi.yildiz:
        _yildizCiz(c, s, merkez, r);
      case _CiziciTipi.onay:
        _onayCiz(c, s, merkez, r);
    }
  }

  void _dambilCiz(Canvas c, Size s, Offset m, double r) {
    final cubukFirca = Paint()
      ..color = renk.withValues(alpha: 0.9)
      ..strokeWidth = r * 0.05
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    c.drawLine(
      Offset(m.dx - r * 0.45, m.dy),
      Offset(m.dx + r * 0.45, m.dy),
      cubukFirca,
    );

    for (int i = 0; i < 2; i++) {
      final ofset = r * (0.35 + i * 0.1);
      final yukseklik = r * (0.35 + i * 0.1);
      final genislik = r * 0.07;

      for (final sign in const [-1.0, 1.0]) {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(m.dx + sign * ofset, m.dy),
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
    }

    _altigenCiz(c, Offset(m.dx, m.dy - r * 0.55), r * 0.15, renk);
  }

  void _yildizCiz(Canvas c, Size s, Offset m, double r) {
    final noktalar = [
      Offset(m.dx - r * 0.5, m.dy + r * 0.3),
      Offset(m.dx - r * 0.25, m.dy + r * 0.15),
      Offset(m.dx, m.dy - r * 0.05),
      Offset(m.dx + r * 0.2, m.dy - r * 0.2),
      Offset(m.dx + r * 0.45, m.dy - r * 0.45),
    ];

    final alanYolu = Path()..moveTo(noktalar.first.dx, m.dy + r * 0.4);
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
            renk.withValues(alpha: 0.24),
            renk.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromCenter(center: m, width: r * 2, height: r * 2)),
    );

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

    for (final n in noktalar) {
      c.drawCircle(n, 4, Paint()..color = renk);
    }

    _elmasCiz(c, Offset(m.dx + r * 0.45, m.dy - r * 0.45), r * 0.18, renk);

    for (int i = 0; i < 5; i++) {
      final aci = (i * 72 + parlama * 60) * pi / 180;
      final uzaklik = r * (0.5 + parlama * 0.05);
      final pos = Offset(
        m.dx + cos(aci) * uzaklik * 0.7,
        m.dy - r * 0.3 + sin(aci) * uzaklik * 0.4,
      );
      _minikYildizCiz(
        c,
        pos,
        r * 0.03,
        renk.withValues(alpha: 0.4 + parlama * 0.3),
      );
    }
  }

  void _onayCiz(Canvas c, Size s, Offset m, double r) {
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
        ..color = renk.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final onayMerkez = Offset(m.dx, m.dy - r * 0.1);
    final onayR = r * 0.18;

    c.drawCircle(
      onayMerkez,
      onayR * (1.25 + parlama * 0.1),
      Paint()..color = renk.withValues(alpha: 0.1 + parlama * 0.06),
    );
    c.drawCircle(
      onayMerkez,
      onayR,
      Paint()..color = renk.withValues(alpha: 0.18),
    );
    c.drawCircle(
      onayMerkez,
      onayR,
      Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final tikYolu = Path()
      ..moveTo(onayMerkez.dx - onayR * 0.4, onayMerkez.dy)
      ..lineTo(onayMerkez.dx - onayR * 0.1, onayMerkez.dy + onayR * 0.35)
      ..lineTo(onayMerkez.dx + onayR * 0.4, onayMerkez.dy - onayR * 0.25);
    c.drawPath(
      tikYolu,
      Paint()
        ..color = renk
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final yaziY = m.dy + r * 0.22;
    for (int i = 0; i < 3; i++) {
      final genislik = r * (0.35 - i * 0.08);
      c.drawLine(
        Offset(m.dx - genislik / 2, yaziY + i * r * 0.08),
        Offset(m.dx + genislik / 2, yaziY + i * r * 0.08),
        Paint()
          ..color = textColor.withValues(alpha: 0.16 - i * 0.03)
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
  bool shouldRepaint(covariant _OnboardingCizici old) {
    return old.tip != tip ||
        old.renk != renk ||
        old.parlama != parlama ||
        old.cardColor != cardColor ||
        old.textColor != textColor;
  }
}
