import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/app_logger.dart';

class PremiumPaywallScreen extends StatefulWidget {
  final String uid;
  const PremiumPaywallScreen({super.key, required this.uid});

  @override
  State<PremiumPaywallScreen> createState() => _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends State<PremiumPaywallScreen> {
  int _seciliPlanIndex = 1; // 0: Aylık, 1: Yıllık (varsayılan)
  bool _isLoading = false;
  final DatabaseService _dbService = DatabaseService();

  final List<Map<String, dynamic>> _planlar = [
    {
      'isim': 'AYLIK',
      'fiyat': '₺79,99',
      'periyot': '/ ay',
      'aciklama': 'Esnek plan',
      'tasarruf': '',
      'populer': false,
    },
    {
      'isim': 'YILLIK',
      'fiyat': '₺499,99',
      'periyot': '/ yıl',
      'aciklama': '₺41,66/ay',
      'tasarruf': '%47 TASARRUF',
      'populer': true,
    }
  ];

  Future<void> _aboneOl() async {
    setState(() => _isLoading = true);
    AppLogger.action('Paywall', 'Ödeme simülasyonu başlatıldı: Plan $_seciliPlanIndex');

    await Future.delayed(const Duration(milliseconds: 1200));

    try {
      await _dbService.upgradeToPremium(widget.uid);
      AppLogger.success('Paywall', 'Ödeme başarılı, üyelik yükseltildi.');
      
      if (mounted) {
        setState(() => _isLoading = false);
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF1E1E1E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFFFD700), width: 1.5),
            ),
            title: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD700), size: 28),
                const SizedBox(width: 12),
                Text(
                  'ARENAYA HOŞ GELDİN!',
                  style: AppFonts.barlowCondensed(
                    color: const Color(0xFFFFD700),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            content: Text(
              'Tebrikler! AstraLift Pro aboneliğiniz başarıyla aktif edildi. Liderlik tablosundaki altın isminiz ve kilitli özellikleriniz artık açık!',
              style: AppFonts.nunito(color: Colors.white70, fontSize: 14),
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
                    color: const Color(0xFFFFD700),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Abonelik başlatılırken hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Stack(
        children: [
          // 1. Arka plan parlayan sarı/altın daireler
          Positioned(
            top: -80,
            right: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFFD700).withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFFB300).withValues(alpha: 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 2. Tek Ekrana Sığan İçerik (Kaydırmasız)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Geri ve Başlık
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Text(
                        'ASTRALIFT PRO',
                        style: AppFonts.barlowCondensed(
                          color: const Color(0xFFFFD700),
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 3,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const Spacer(flex: 1),

                  // Kapsayıcı İkon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFD700).withValues(alpha: 0.08),
                        border: Border.all(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD700),
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Center(
                    child: Text(
                      'GÜCÜNÜ VE STATÜNÜ KANITLA',
                      style: AppFonts.barlowCondensed(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      'Sınırları aşın, Pro özelliklerle arenayı domine edin.',
                      textAlign: TextAlign.center,
                      style: AppFonts.nunito(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),

                  // Pro Avantajlar (Glassmorphism, Daha kompakt dikey sıralı)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.02),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            _proOzellikSatiri(
                              Icons.workspace_premium_rounded,
                              'Özel Pro Rozeti & Altın İsim',
                              'Liderlik tablosunda altın renginde parlayarak fark yaratın.',
                            ),
                            const Divider(color: Colors.white12, height: 16),
                            _proOzellikSatiri(
                              Icons.insights_rounded,
                              'Gelişmiş Kilo Analitiği',
                              'Kilo değişim grafiğinizi açın, vücut analizinizi takip edin.',
                            ),
                            const Divider(color: Colors.white12, height: 16),
                            _proOzellikSatiri(
                              Icons.trending_up_rounded,
                              'Rekorsuz Limit Yok (PR)',
                              'Egzersizlerdeki rekor gelişim geçmişinizi detaylı inceleyin.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),

                  // Yan Yana Plan Seçiciler (Dikey alan kazanmak için Row olarak yapıldı)
                  Row(
                    children: List.generate(2, (index) {
                      final plan = _planlar[index];
                      final secili = _seciliPlanIndex == index;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _seciliPlanIndex = index),
                          child: Container(
                            margin: EdgeInsets.only(
                              left: index == 1 ? 8 : 0,
                              right: index == 0 ? 8 : 0,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: secili 
                                  ? const Color(0xFFFFD700).withValues(alpha: 0.06)
                                  : const Color(0xFF1A1A1A),
                              border: Border.all(
                                color: secili 
                                    ? const Color(0xFFFFD700) 
                                    : Colors.white10,
                                width: secili ? 1.5 : 1,
                              ),
                              boxShadow: secili ? [
                                BoxShadow(
                                  color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                )
                              ] : null,
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Column(
                                  children: [
                                    Text(
                                      plan['isim'],
                                      style: AppFonts.barlowCondensed(
                                        color: secili ? const Color(0xFFFFD700) : Colors.white70,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      plan['fiyat'],
                                      style: AppFonts.barlowCondensed(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      plan['periyot'],
                                      style: AppFonts.nunito(
                                        color: Colors.white54,
                                        fontSize: 10,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      plan['aciklama'],
                                      style: AppFonts.nunito(
                                        color: secili ? Colors.white70 : Colors.white38,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                if (plan['populer'])
                                  Positioned(
                                    top: -20,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFD700),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'POPÜLER',
                                          style: AppFonts.barlowCondensed(
                                            color: Colors.black,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const Spacer(flex: 2),

                  // Abone Ol Butonu
                  ElevatedButton(
                    onPressed: _isLoading ? null : _aboneOl,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD700),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 3,
                      shadowColor: const Color(0xFFFFD700).withValues(alpha: 0.25),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.black,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'PRO ÜYELİĞİ BAŞLAT',
                            style: AppFonts.barlowCondensed(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // Yasal Bilgilendirme
                  Text(
                    'İstediğiniz zaman profil sayfasından üyeliğinizi sıfırlayabilirsiniz. Ödeme tamamen simüle edilmiştir.',
                    textAlign: TextAlign.center,
                    style: AppFonts.nunito(
                      color: Colors.white24,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _proOzellikSatiri(IconData icon, String baslik, String aciklama) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFFFD700), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: AppFonts.nunito(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                aciklama,
                style: AppFonts.nunito(
                  color: Colors.white54,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}
