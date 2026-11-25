import 'dart:async';
import 'package:flutter/material.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/theme/app_theme.dart';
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

  // Icon animation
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

    _ikonOlcek = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _animKontrolcu, curve: Curves.easeInOut),
    );
  }

  void _zamanlayiciBaslat() {
    setState(() => _kalanSure = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_kalanSure > 0) {
        setState(() => _kalanSure--);
      } else {
        _timer?.cancel();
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Doğrulama linki e-postanıza yeniden gönderildi.',
              style: AppFonts.nunito(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF66BB6A),
          ),
        );
        _zamanlayiciBaslat();
      }
    } catch (e) {
      if (mounted) {
        final errStr = e.toString().toLowerCase();
        if (errStr.contains('over_email_send_rate_limit') ||
            errStr.contains('rate limit exceeded') ||
            errStr.contains('429')) {
          _hataGoster(
            'Çok fazla e-posta gönderildi. Lütfen biraz bekleyip tekrar deneyin.',
          );
        } else {
          _hataGoster('Link gönderilirken bir hata oluştu. Lütfen tekrar deneyin.');
        }
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _dogrulamayiKontrolEt() async {
    setState(() => _yukleniyor = true);

    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        // En güncel durumu Supabase Auth sunucusundan alıyoruz
        await currentUser.reload();
        
        final updatedUser = _authService.currentUser;
        if (updatedUser != null && updatedUser.emailVerified) {
          // Supabase veritabanı durumunu güncelliyoruz
          await _databaseService.verifyUserEmail(updatedUser.uid);
          
          final profile = await _databaseService.getUserProfile(updatedUser.uid);

          if (mounted) {
            if (profile != null && profile.isProfileCompleted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const AnaEkran()),
                (route) => false,
              );
            } else {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const ProfilTamamlamaEkrani()),
                (route) => false,
              );
            }
          }
        } else {
          if (mounted) {
            _hataGoster('E-posta adresiniz henüz doğrulanmamış. Lütfen gelen kutunuzdaki onay linkine tıklayın.');
          }
        }
      }
    } catch (e) {
      if (mounted) {
        _hataGoster('Doğrulama kontrolü sırasında bir hata oluştu. Lütfen tekrar deneyin.');
      }
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _iptalVeGeriDon() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
          style: AppFonts.nunito(fontSize: 14, color: context.textColor60),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Geri Dön',
              style: AppFonts.nunito(
                color: context.textColor38,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'İptal Et ve Çık',
              style: AppFonts.nunito(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const GirisEkrani()),
          (route) => false,
        );
      }
    }
  }

  void _hataGoster(String mesaj) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mesaj,
                style: AppFonts.nunito(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFFEF5350),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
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
          onPressed: _iptalVeGeriDon,
        ),
      ),
      body: Stack(
        children: [
          // Arka plan gradyanı
          Positioned(
            top: -50,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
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
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Nabız animasyonlu mail ikonu
                    ScaleTransition(
                      scale: _ikonOlcek,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.primaryColor.withValues(alpha: 0.1),
                          border: Border.all(
                            color: context.primaryColor.withValues(alpha: 0.3),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: context.primaryColor.withValues(alpha: 0.15),
                              blurRadius: 30,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.mark_email_read_outlined,
                          color: context.primaryColor,
                          size: 50,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Center(
                      child: Text(
                        'E-POSTA DOĞRULAMA',
                        style: AppFonts.barlowCondensed(
                          fontSize: 36,
                          letterSpacing: 4,
                          color: context.textColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '"${widget.email}"\nadresine bir doğrulama linki gönderdik.\n\nE-postanızdaki onay linkine tıkladıktan sonra aşağıdaki butona basarak doğrulama durumunu kontrol edin.',
                      textAlign: TextAlign.center,
                      style: AppFonts.nunito(
                        fontSize: 14,
                        color: context.textColor70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Doğrulamayı Kontrol Et Butonu
                    GestureDetector(
                      onTap: _yukleniyor ? null : _dogrulamayiKontrolEt,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: context.primaryColor,
                          boxShadow: [
                            BoxShadow(
                              color: context.primaryColor.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 12,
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
                                  'DOĞRULAMAYI KONTROL ET',
                                  style: AppFonts.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: context.onPrimaryColor,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Kodu Yeniden Gönder
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _kalanSure > 0
                              ? 'Tekrar göndermek için: $_kalanSure sn'
                              : 'Link size ulaşmadı mı? ',
                          style: AppFonts.nunito(color: context.textColor54, fontSize: 13),
                        ),
                        if (_kalanSure == 0)
                          GestureDetector(
                            onTap: _yukleniyor ? null : _linkiYenidenGonder,
                            child: Text(
                              'Yeniden Gönder',
                              style: AppFonts.nunito(
                                color: context.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                      ],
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
