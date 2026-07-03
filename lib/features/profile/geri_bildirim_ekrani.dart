import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';

class GeriBildirimEkrani extends StatefulWidget {
  const GeriBildirimEkrani({super.key});

  @override
  State<GeriBildirimEkrani> createState() => _GeriBildirimEkraniState();
}

class _GeriBildirimEkraniState extends State<GeriBildirimEkrani> with ScreenLogger {
  @override
  String get screenTag => 'GeriBildirim';

  final _formKey = GlobalKey<FormState>();
  final _mesajKontrolcu = TextEditingController();
  final _dbService = DatabaseService();
  
  String _seciliTip = 'Dilek';
  bool _yukleniyor = false;

  final List<Map<String, dynamic>> _tipler = [
    {
      'label': 'Dilek',
      'icon': Icons.stars_rounded,
      'color': const Color(0xFF00E5FF),
      'description': 'Uygulamada görmek istediğiniz yeni özellikler.',
    },
    {
      'label': 'Şikayet',
      'icon': Icons.report_problem_rounded,
      'color': const Color(0xFFEF5350),
      'description': 'Deneyiminizi olumsuz etkileyen sorunlar.',
    },
    {
      'label': 'Öneri',
      'icon': Icons.lightbulb_rounded,
      'color': const Color(0xFFFFD600),
      'description': 'Uygulamayı geliştirecek yaratıcı fikirleriniz.',
    },
    {
      'label': 'Hata Bildirimi',
      'icon': Icons.bug_report_rounded,
      'color': const Color(0xFFFF9100),
      'description': 'Teknik aksaklıklar, çökme ve hatalar.',
    },
  ];

  Color get _seciliRenk {
    return _tipler.firstWhere((t) => t['label'] == _seciliTip)['color'] as Color;
  }

  @override
  void dispose() {
    _mesajKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    if (!_formKey.currentState!.validate()) return;
    
    final user = AuthService().currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Geri bildirim göndermek için oturum açmalısınız.',
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFEF5350),
        ),
      );
      return;
    }

    AppLogger.action('GeriBildirim', 'Gönderiliyor: $_seciliTip');
    setState(() => _yukleniyor = true);

    try {
      await _dbService.sendFeedback(
        uid: user.uid,
        tip: _seciliTip,
        mesaj: _mesajKontrolcu.text,
      );

      if (mounted) {
        _mesajKontrolcu.clear();
        _basariDialoguGoster();
      }
    } catch (e, st) {
      AppLogger.error('GeriBildirim', 'Gönderim hatası', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Geri bildirim gönderilemedi. Lütfen tekrar deneyin.',
              style: AppFonts.nunito(color: Colors.white),
            ),
            backgroundColor: const Color(0xFFEF5350),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  void _basariDialoguGoster() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Basari',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final scale = CurvedAnimation(parent: anim1, curve: Curves.elasticOut).value;
        return Transform.scale(
          scale: scale.clamp(0.0, 1.0),
          child: AlertDialog(
            backgroundColor: context.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: _seciliRenk.withValues(alpha: 0.3), width: 1.5),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _seciliRenk.withValues(alpha: 0.1),
                    border: Border.all(color: _seciliRenk, width: 2),
                  ),
                  child: Icon(
                    Icons.check_circle_outline_rounded,
                    color: _seciliRenk,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'ALINDI!',
                  style: AppFonts.barlowCondensed(
                    fontSize: 28,
                    letterSpacing: 2,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Geri bildiriminiz başarıyla iletildi. AstraLift\'i geliştirmemize yardımcı olduğunuz için teşekkür ederiz!',
                  textAlign: TextAlign.center,
                  style: AppFonts.nunito(
                    fontSize: 14,
                    color: context.textColor70,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () {
                    // Close dialog and pop feedback screen
                    Navigator.of(context).pop(); // dialog
                    Navigator.of(this.context).pop(); // feedback screen
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        colors: [
                          context.primaryColor,
                          context.secondaryColor,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: context.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'ANA SAYFAYA DÖN',
                        style: AppFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: context.textColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'DİLEK & ŞİKAYET KUTUSU',
          style: AppFonts.barlowCondensed(
            fontSize: 26,
            color: context.textColor,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Background glows matching app_theme style
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.secondaryColor.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            right: -60,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    context.primaryColor.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- BÖLÜM BAŞLIĞI 1 ---
                    Text(
                      'GERİ BİLDİRİM TÜRÜ SEÇİN',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.secondaryColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Feedback Type Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.25,
                      ),
                      itemCount: _tipler.length,
                      itemBuilder: (context, index) {
                        final tip = _tipler[index];
                        final label = tip['label'] as String;
                        final icon = tip['icon'] as IconData;
                        final color = tip['color'] as Color;
                        final isSelected = _seciliTip == label;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _seciliTip = label;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? color.withValues(alpha: 0.08)
                                  : context.cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected
                                    ? color
                                    : context.textColor05,
                                width: isSelected ? 1.5 : 1.0,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.15),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      )
                                    ]
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Icon(
                                  icon,
                                  color: isSelected ? color : context.textColor38,
                                  size: 26,
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label.toUpperCase(),
                                      style: AppFonts.barlowCondensed(
                                        fontSize: 18,
                                        color: isSelected ? context.textColor : context.textColor54,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tip['description'] as String,
                                      style: AppFonts.nunito(
                                        fontSize: 9,
                                        color: isSelected ? context.textColor70 : context.textColor30,
                                        height: 1.2,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // --- BÖLÜM BAŞLIĞI 2 ---
                    Text(
                      'MESAJINIZ',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _seciliRenk,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Text Field
                    TextFormField(
                      controller: _mesajKontrolcu,
                      maxLines: 8,
                      maxLength: 1000,
                      keyboardType: TextInputType.multiline,
                      style: AppFonts.nunito(color: context.textColor, fontSize: 15),
                      cursorColor: _seciliRenk,
                      buildCounter: (
                        context, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) {
                        return Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '$currentLength / $maxLength',
                            style: AppFonts.nunito(
                              color: isFocused ? _seciliRenk : context.textColor30,
                              fontSize: 11,
                              fontWeight: isFocused ? FontWeight.w600 : FontWeight.normal,
                            ),
                          ),
                        );
                      },
                      decoration: InputDecoration(
                        hintText: 'Lütfen detayları buraya yazın...',
                        hintStyle: AppFonts.nunito(color: context.textColor24, fontSize: 14),
                        filled: true,
                        fillColor: context.cardColor,
                        contentPadding: const EdgeInsets.all(18),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: context.textColor10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: _seciliRenk, width: 1.5),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: Color(0xFFEF5350)),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: Color(0xFFEF5350), width: 1.5),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                           return 'Lütfen geri bildirim mesajınızı girin.';
                        }
                        if (value.trim().length < 10) {
                          return 'Lütfen en az 10 karakter içeren açıklayıcı bir mesaj yazın.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    GestureDetector(
                      onTap: _yukleniyor ? null : _gonder,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: context.primaryColor,
                          boxShadow: [
                            BoxShadow(
                              color: context.primaryColor.withValues(alpha: 0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: _yukleniyor
                              ? SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      context.onPrimaryColor,
                                    ),
                                  ),
                                )
                              : Text(
                                  'GERİ BİLDİRİM GÖNDER',
                                  style: AppFonts.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: context.onPrimaryColor,
                                    letterSpacing: 1,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
