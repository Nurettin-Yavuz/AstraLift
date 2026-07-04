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
      'isim': 'AYLIK ÜYELİK',
      'fiyat': '₺79,99',
      'periyot': '/ ay',
      'aciklama': 'Esnek plan, istediğin zaman iptal et',
      'populer': false,
    },
    {
      'isim': 'YILLIK ÜYELİK',
      'fiyat': '₺499,99',
      'periyot': '/ yıl',
      'aciklama': 'Yıllık öde, %47 tasarruf et (₺41.66/ay)',
      'populer': true,
    }
  ];

  Future<void> _aboneOl() async {
    setState(() => _isLoading = true);
    AppLogger.action('Paywall', 'Ödeme simülasyonu başlatıldı: Plan $_seciliPlanIndex');

    // 1 saniye ödeme yapılıyor gibi simüle et
    await Future.delayed(const Duration(milliseconds: 1200));

    try {
      await _dbService.upgradeToPremium(widget.uid);
      AppLogger.success('Paywall', 'Ödeme başarılı, üyelik yükseltildi.');
      
      if (mounted) {
        setState(() => _isLoading = false);
        // Tebrikler diyaloğu göster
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
                const Text('👑', style: TextStyle(fontSize: 28)),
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
                  Navigator.pop(ctx); // Kapat diyalog
                  Navigator.pop(context); // Kapat paywall ekranı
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
      backgroundColor: const Color(0xFF121212), // Deep black background
      body: Stack(
        children: [
          // 1. Arka plan parlayan sarı/altın daireler
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFFD700).withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFFB300).withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 2. İçerik scroll edilebilir
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
                      const SizedBox(width: 48), // Dengelemek için
                    ],
                  ),
                  const SizedBox(height: 30),

                  // Kapsayıcı İkon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFD700).withValues(alpha: 0.1),
                        border: Border.all(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.2),
                          width: 2,
                        ),
                      ),
                      child: const Text(
                        '👑',
                        style: TextStyle(fontSize: 48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Center(
                    child: Text(
                      'GÜCÜNÜ VE STATÜNÜ KANITLA',
                      style: AppFonts.barlowCondensed(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Sınırları aşın, Pro özelliklerle arenayı domine edin.',
                      textAlign: TextAlign.center,
                      style: AppFonts.nunito(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Pro Avantajlar Kartı (Glassmorphism)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            _proOzellikSatiri(
                              '👑 Altın İsim & Özel Rozet',
                              'Liderlik tablosunda altın renginde parlayarak fark yaratın.',
                            ),
                            const Divider(color: Colors.white12, height: 24),
                            _proOzellikSatiri(
                              '📈 Gelişmiş Kilo Analitiği',
                              'Kilo değişim grafiğinizi açın, vücut analizinizi takip edin.',
                            ),
                            const Divider(color: Colors.white12, height: 24),
                            _proOzellikSatiri(
                              '🚀 Rekorsuz Limit Yok (PR)',
                              'Egzersizlerdeki rekor gelişim geçmişinizi detaylı inceleyin.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Plan Seçici
                  ...List.generate(2, (index) {
                    final plan = _planlar[index];
                    final secili = _seciliPlanIndex == index;
                    return GestureDetector(
                      onTap: () => setState(() => _seciliPlanIndex = index),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: secili 
                              ? const Color(0xFFFFD700).withValues(alpha: 0.08)
                              : const Color(0xFF1E1E1E),
                          border: Border.all(
                            color: secili 
                                ? const Color(0xFFFFD700) 
                                : Colors.white12,
                            width: secili ? 2 : 1,
                          ),
                          boxShadow: secili ? [
                            BoxShadow(
                              color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                              blurRadius: 12,
                              spreadRadius: 1,
                            )
                          ] : null,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              secili ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                              color: secili ? const Color(0xFFFFD700) : Colors.white54,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        plan['isim'],
                                        style: AppFonts.nunito(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (plan['populer']) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFD700),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            'POPÜLER',
                                            style: AppFonts.barlowCondensed(
                                              color: Colors.black,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      ]
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    plan['aciklama'],
                                    style: AppFonts.nunito(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  )
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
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
                                )
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 30),

                  // Abone Ol Butonu
                  ElevatedButton(
                    onPressed: _isLoading ? null : _aboneOl,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD700),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                      shadowColor: const Color(0xFFFFD700).withValues(alpha: 0.3),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.black,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'PRO ÜYELİĞİ BAŞLAT',
                            style: AppFonts.barlowCondensed(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // Güvenlik & İptal Sözleşmesi Bilgisi
                  Text(
                    'İstediğiniz zaman SharedPreferences / Ayarlar üzerinden üyeliğinizi sıfırlayabilirsiniz. Bu ödeme tamamen simüle edilmiştir, gerçek bir tahsilat yapılmaz.',
                    textAlign: TextAlign.center,
                    style: AppFonts.nunito(
                      color: Colors.white30,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _proOzellikSatiri(String baslik, String aciklama) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: AppFonts.nunito(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                aciklama,
                style: AppFonts.nunito(
                  color: Colors.white54,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }
}
