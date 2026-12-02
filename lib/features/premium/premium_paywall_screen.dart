import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/app_logger.dart';

class PremiumPaywallScreen extends StatefulWidget {
  final String uid;
  const PremiumPaywallScreen({super.key, required this.uid});

  @override
  State<PremiumPaywallScreen> createState() => _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends State<PremiumPaywallScreen> {
  int _seciliPlanIndex = 1; // 0: Aylik, 1: Yillik (varsayilan)
  bool _isLoading = false;
  final DatabaseService _dbService = DatabaseService();

  final List<_ProPlan> _planlar = const [
    _ProPlan(
      isim: 'AYLIK',
      tam: '79',
      kurus: ',99',
      periyot: '/ ay',
      aciklama: 'Esnek plan',
      tasarruf: '',
      populer: false,
    ),
    _ProPlan(
      isim: 'YILLIK',
      tam: '499',
      kurus: ',99',
      periyot: '/ yıl',
      aciklama: '₺41,66 / ay',
      tasarruf: '%47 TASARRUF',
      populer: true,
    ),
  ];

  Color _proAccent(BuildContext context) =>
      context.isDarkMode ? const Color(0xFFEAB308) : const Color(0xFFB45309);

  Future<void> _aboneOl() async {
    setState(() => _isLoading = true);
    AppLogger.action(
      'Paywall',
      'Ödeme simülasyonu başlatıldı: Plan $_seciliPlanIndex',
    );

    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    try {
      await _dbService.upgradeToPremium(widget.uid);
      if (!mounted) return;
      AppLogger.success('Paywall', 'Ödeme başarılı, üyelik yükseltildi.');

      setState(() => _isLoading = false);
      final proColor = _proAccent(context);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: context.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.xlBorder,
            side: BorderSide(
              color: proColor.withValues(alpha: 0.45),
              width: AppColors.hairlineBorderWidth,
            ),
          ),
          title: Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: proColor,
                size: 26,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'ARENAYA HOŞ GELDİN',
                  style: AppFonts.barlowCondensed(
                    color: proColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Tebrikler! AstraLift Pro aboneliğiniz başarıyla aktif edildi. Liderlik tablosundaki altın isminiz ve kilitli özellikleriniz artık açık.',
            style: AppFonts.nunito(
              color: context.mutedTextColor,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              child: Text(
                'HARİKA',
                style: AppFonts.nunito(
                  color: proColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppFailure.fromException(e).message),
          backgroundColor: context.dangerColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final proColor = _proAccent(context);

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - AppSpacing.xl,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Ust bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              color: context.textColor,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Text(
                            'ASTRALIFT PRO',
                            style: AppFonts.barlowCondensed(
                              color: proColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.5,
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),

                      const Spacer(flex: 1),

                      // Baslik bolumu
                      Center(
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.xlBorder,
                            color: proColor.withValues(alpha: 0.1),
                            border: Border.all(
                              color: proColor.withValues(alpha: 0.35),
                              width: AppColors.hairlineBorderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.workspace_premium_rounded,
                            color: proColor,
                            size: 30,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'GÜCÜNÜ VE STATÜNÜ KANITLA',
                        textAlign: TextAlign.center,
                        style: AppFonts.barlowCondensed(
                          color: context.textColor,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Sınırları aşın, Pro özelliklerle arenayı domine edin.',
                        textAlign: TextAlign.center,
                        style: AppFonts.nunito(
                          color: context.mutedTextColor,
                          fontSize: 13,
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Pro ozellikler karti (ince kenarlikli tek yuzey)
                      AppCard(
                        radius: AppRadius.lg,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Column(
                          children: [
                            _proOzellikSatiri(
                              context,
                              proColor,
                              Icons.workspace_premium_rounded,
                              'Özel Pro Rozeti & Altın İsim',
                              'Liderlik tablosunda altın renginde parlayarak fark yaratın.',
                            ),
                            Divider(
                              color: context.dividerColor,
                              height: AppSpacing.lg,
                            ),
                            _proOzellikSatiri(
                              context,
                              proColor,
                              Icons.insights_rounded,
                              'Gelişmiş Kilo Analitiği',
                              'Kilo değişim grafiğinizi açın, vücut analizinizi takip edin.',
                            ),
                            Divider(
                              color: context.dividerColor,
                              height: AppSpacing.lg,
                            ),
                            _proOzellikSatiri(
                              context,
                              proColor,
                              Icons.trending_up_rounded,
                              'Rekorsuz Limit Yok (PR)',
                              'Egzersizlerdeki rekor gelişim geçmişinizi detaylı inceleyin.',
                            ),
                          ],
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Yan yana plan seciciler
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: List.generate(_planlar.length, (index) {
                          final plan = _planlar[index];
                          final secili = _seciliPlanIndex == index;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: index == 1 ? AppSpacing.sm : 0,
                                right: index == 0 ? AppSpacing.sm : 0,
                              ),
                              child: AppCard(
                                onTap: () =>
                                    setState(() => _seciliPlanIndex = index),
                                radius: AppRadius.lg,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.md,
                                ),
                                backgroundColor: secili
                                    ? proColor.withValues(alpha: 0.08)
                                    : context.cardColor,
                                borderColor: secili
                                    ? proColor
                                    : context.surfaceBorderColor,
                                borderWidth: secili
                                    ? 1.5
                                    : AppColors.hairlineBorderWidth,
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          plan.isim,
                                          style: AppFonts.nunito(
                                            color: secili
                                                ? proColor
                                                : context.mutedTextColor,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                        if (plan.populer) ...[
                                          const SizedBox(width: AppSpacing.xs),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: proColor,
                                              borderRadius:
                                                  AppRadius.pillBorder,
                                            ),
                                            child: Text(
                                              'POPÜLER',
                                              style: AppFonts.nunito(
                                                color: context.isDarkMode
                                                    ? Colors.black
                                                    : Colors.white,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    RichText(
                                      textAlign: TextAlign.center,
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '₺',
                                            style: AppFonts.nunito(
                                              color: context.mutedTextColor,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          TextSpan(
                                            text: plan.tam,
                                            style: AppFonts.barlowCondensed(
                                              color: context.textColor,
                                              fontSize: 28,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          TextSpan(
                                            text: plan.kurus,
                                            style: AppFonts.nunito(
                                              color: context.mutedTextColor,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      plan.periyot,
                                      style: AppFonts.nunito(
                                        color: context.mutedTextColor,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      plan.aciklama,
                                      style: AppFonts.nunito(
                                        color: secili
                                            ? context.textColor70
                                            : context.mutedTextColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),

                      const Spacer(flex: 2),

                      AppButton(
                        label: 'PRO ÜYELİĞİ BAŞLAT',
                        isLoading: _isLoading,
                        isFullWidth: true,
                        onPressed: _isLoading ? null : _aboneOl,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      Text(
                        'İstediğiniz zaman profil sayfasından üyeliğinizi sıfırlayabilirsiniz. Ödeme tamamen simüle edilmiştir.',
                        textAlign: TextAlign.center,
                        style: AppFonts.nunito(
                          color: context.mutedTextColor,
                          fontSize: 10,
                          height: 1.35,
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

  Widget _proOzellikSatiri(
    BuildContext context,
    Color proColor,
    IconData icon,
    String baslik,
    String aciklama,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: proColor, size: 18),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: AppFonts.nunito(
                  color: context.textColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                aciklama,
                style: AppFonts.nunito(
                  color: context.mutedTextColor,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProPlan {
  const _ProPlan({
    required this.isim,
    required this.tam,
    required this.kurus,
    required this.periyot,
    required this.aciklama,
    required this.tasarruf,
    required this.populer,
  });

  final String isim;
  final String tam;
  final String kurus;
  final String periyot;
  final String aciklama;
  final String tasarruf;
  final bool populer;
}
