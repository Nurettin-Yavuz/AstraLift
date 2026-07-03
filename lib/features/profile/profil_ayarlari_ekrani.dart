import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/security/input_validator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/app_logger.dart';
import '../../core/theme/theme_manager.dart';
import '../../core/models/user_profile.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../auth/giris_ekrani.dart';

class ProfilAyarlariEkrani extends StatefulWidget {
  final UserProfile? profile;
  const ProfilAyarlariEkrani({super.key, this.profile});

  @override
  State<ProfilAyarlariEkrani> createState() => _ProfilAyarlariEkraniState();
}

class _ProfilAyarlariEkraniState extends State<ProfilAyarlariEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayNameKontrolcu;
  late final TextEditingController _boyKontrolcu;
  late final TextEditingController _kiloKontrolcu;
  final _dbService = DatabaseService();
  String? _photoUrl;

  bool _yukleniyor = false;
  bool _bildirimlerAcik = true;

  final List<String> _gunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  final List<String> _kasGruplari = [
    'Göğüs',
    'Sırt',
    'Bacak',
    'Omuz',
    'Biceps',
    'Triceps',
    'Karın',
    'Kardiyo',
  ];

  late final Map<String, bool> _aktifGunler = {};
  late final Map<String, List<String>> _seciliKasGruplari = {};

  int get _aktifGunSayisi => _aktifGunler.values.where((active) => active).length;

  @override
  void initState() {
    super.initState();
    final user = AuthService().currentUser;
    _displayNameKontrolcu = TextEditingController(
      text: widget.profile?.displayName ?? user?.displayName ?? 'Sporcu',
    );
    _boyKontrolcu = TextEditingController(
      text: widget.profile != null && widget.profile!.boy > 0
          ? widget.profile!.boy.toInt().toString()
          : '',
    );
    _kiloKontrolcu = TextEditingController(
      text: widget.profile != null && widget.profile!.kilo > 0
          ? widget.profile!.kilo.toInt().toString()
          : '',
    );
    _photoUrl = widget.profile?.photoUrl;

    // Initialize workout program from current profile
    for (var gun in _gunler) {
      final kaslar = widget.profile?.antrenmanProgrami[gun] ?? [];
      _aktifGunler[gun] = kaslar.isNotEmpty;
      _seciliKasGruplari[gun] = List<String>.from(kaslar);
    }

    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bildirimlerAcik = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  Future<void> _saveNotificationPreference(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    setState(() {
      _bildirimlerAcik = value;
    });
  }

  @override
  void dispose() {
    _displayNameKontrolcu.dispose();
    _boyKontrolcu.dispose();
    _kiloKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (!_formKey.currentState!.validate()) return;

    if (_aktifGunSayisi == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lütfen en az 1 antrenman günü seçin.',
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: const Color(0xFFEF5350),
        ),
      );
      return;
    }

    setState(() => _yukleniyor = true);

    try {
      final user = AuthService().currentUser;
      if (user != null) {
        final adSoyad = InputValidator.sanitizeDisplayName(
          _displayNameKontrolcu.text,
        );
        final boy = InputValidator.clampHeight(
          double.parse(_boyKontrolcu.text.replaceAll(',', '.')),
        );
        final kilo = InputValidator.clampBodyWeight(
          double.parse(_kiloKontrolcu.text.replaceAll(',', '.')),
        );

        final programToSave = <String, List<String>>{};
        for (var gun in _gunler) {
          if (_aktifGunler[gun] == true) {
            programToSave[gun] = _seciliKasGruplari[gun] ?? [];
          } else {
            programToSave[gun] = [];
          }
        }

        // 1. Update Supabase Auth displayName if changed
        if (user.displayName != adSoyad) {
          await user.updateDisplayName(adSoyad);
          await user.reload();
        }

        // 2. Update Supabase profile and weight history
        await _dbService.updateProfile(
          uid: user.uid,
          displayName: adSoyad,
          boy: boy,
          kilo: kilo,
          sporGunu: _aktifGunSayisi,
          antrenmanProgrami: programToSave,
          photoUrl: _photoUrl,
        );

        // 3. Refresh Notifications
        final updatedProfile = UserProfile(
          uid: user.uid,
          email: user.email,
          displayName: adSoyad,
          boy: boy,
          kilo: kilo,
          sporGunu: _aktifGunSayisi,
          antrenmanProgrami: programToSave,
          isProfileCompleted: true,
          photoUrl: _photoUrl,
        );
        await NotificationService().refreshWorkoutNotifications(updatedProfile);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Profil başarıyla güncellendi.',
                style: AppFonts.nunito(color: Colors.white),
              ),
              backgroundColor: const Color(0xFF66BB6A),
            ),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profil güncellenirken bir hata oluştu. Lütfen tekrar deneyin.',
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

  Future<void> _cikisYap(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Çıkış Yap',
          style: AppFonts.barlowCondensed(fontSize: 24, color: context.textColor, letterSpacing: 1),
        ),
        content: Text(
          'Hesabından çıkmak istediğine emin misin?',
          style: AppFonts.nunito(fontSize: 14, color: context.textColor60),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('İPTAL', style: AppFonts.nunito(color: context.textColor38, fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('ÇIKIŞ', style: AppFonts.nunito(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      // Önce hemen giriş ekranına geç, çıkış arka planda tamamlansın
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GirisEkrani()),
        (route) => false,
      );
      // signOut arka planda çalışır
      AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: context.scaffoldBackgroundColor,
        body: Center(child: CircularProgressIndicator(color: context.secondaryColor)),
      );
    }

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
          'PROFİL AYARLARI',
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
          // Background glows
          Positioned(
            top: -50,
            left: -50,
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
            bottom: 100,
            right: -50,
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
                    // --- PROFİL FOTOĞRAFI ALANI ---
                    Center(
                      child: Stack(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [context.secondaryColor, context.primaryColor],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: context.secondaryColor.withValues(alpha: 0.25),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Container(
                              margin: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.cardColor,
                              ),
                              child: ClipOval(
                                child: _buildAvatarImage(_photoUrl, _displayNameKontrolcu.text, context),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: _profilResmiSec,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: context.secondaryColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: context.scaffoldBackgroundColor, width: 2),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- BİLGİ DÜZENLEME BAŞLIĞI ---
                    Text(
                      'KİŞİSEL BİLGİLER',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.secondaryColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // İsim Soyisim Girişi
                    TextFormField(
                      controller: _displayNameKontrolcu,
                      style: AppFonts.nunito(color: context.textColor),
                      decoration: _inputDekorasyonu(
                        label: 'Ad Soyad',
                        ikon: Icons.person_outline_rounded,
                      ),
                      validator: InputValidator.validateDisplayName,
                    ),
                    const SizedBox(height: 16),

                    // Boy ve Kilo Girişi (Yan yana)
                    Row(
                      children: [
                        // Boy
                        Expanded(
                          child: TextFormField(
                            controller: _boyKontrolcu,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AppFonts.nunito(color: context.textColor),
                            decoration: _inputDekorasyonu(
                              label: 'Boy (cm)',
                              ikon: Icons.height_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Gerekli.';
                              }
                              final boyVal = double.tryParse(value.replaceAll(',', '.'));
                              if (boyVal == null || boyVal < 100 || boyVal > 250) {
                                return 'Geçersiz.';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Kilo
                        Expanded(
                          child: TextFormField(
                            controller: _kiloKontrolcu,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AppFonts.nunito(color: context.textColor),
                            decoration: _inputDekorasyonu(
                              label: 'Kilo (kg)',
                              ikon: Icons.monitor_weight_outlined,
                            ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Gerekli.';
                                }
                                final kiloVal = double.tryParse(value.replaceAll(',', '.'));
                                if (kiloVal == null || kiloVal < 30 || kiloVal > 350) {
                                  return 'Geçersiz.';
                                }
                                return null;
                              },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // --- BİLDİRİM AYARLARI ---
                    Text(
                      'BİLDİRİM TERCİHLERİ',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.secondaryColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.textColor10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _bildirimlerAcik ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                                color: _bildirimlerAcik ? context.secondaryColor : context.textColor30,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Motivasyon Bildirimleri',
                                style: AppFonts.nunito(
                                  color: context.textColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: _bildirimlerAcik,
                            onChanged: (val) => _saveNotificationPreference(val),
                            activeThumbColor: context.secondaryColor,
                            activeTrackColor: context.secondaryColor.withValues(alpha: 0.3),
                            inactiveThumbColor: Colors.grey[700],
                            inactiveTrackColor: context.textColor10,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // --- TEMA VE GÖRÜNÜM AYARLARI ---
                    Text(
                      'TEMA AYARLARI',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.secondaryColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.textColor10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                ThemeManager.instance.themeMode == ThemeMode.dark
                                    ? Icons.dark_mode_rounded
                                    : ThemeManager.instance.themeMode == ThemeMode.light
                                        ? Icons.light_mode_rounded
                                        : Icons.brightness_auto_rounded,
                                color: context.secondaryColor,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Uygulama Teması',
                                style: AppFonts.nunito(
                                  color: context.textColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          DropdownButton<ThemeMode>(
                            value: ThemeManager.instance.themeMode,
                            dropdownColor: context.cardColor,
                            underline: const SizedBox(),
                            icon: Icon(Icons.arrow_drop_down_rounded, color: context.textColor54),
                            items: [
                              DropdownMenuItem(
                                value: ThemeMode.dark,
                                child: Text('Koyu Tema', style: AppFonts.nunito(color: context.textColor, fontSize: 14)),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.light,
                                child: Text('Açık Tema', style: AppFonts.nunito(color: context.textColor, fontSize: 14)),
                              ),
                              DropdownMenuItem(
                                value: ThemeMode.system,
                                child: Text('Sistem Teması', style: AppFonts.nunito(color: context.textColor, fontSize: 14)),
                              ),
                            ],
                            onChanged: (ThemeMode? value) {
                              if (value != null) {
                                ThemeManager.instance.setThemeMode(value);
                                setState(() {});
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // --- PROGRAM DÜZENLEME BAŞLIĞI ---
                    Text(
                      'HAFTALIK ANTRENMAN PROGRAMI',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: context.primaryColor,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._gunler.map((gun) => _gunlukProgramKarti(gun)),
                    const SizedBox(height: 16),

                    // Haftalık Toplam Spor Günü
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: context.cardColor,
                        border: Border.all(color: context.textColor10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Haftalık Toplam Spor Günü:',
                            style: AppFonts.nunito(
                              fontSize: 13,
                              color: context.textColor70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$_aktifGunSayisi Gün',
                            style: AppFonts.barlowCondensed(
                              fontSize: 22,
                              color: context.secondaryColor,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Kaydet Butonu
                    GestureDetector(
                      onTap: _yukleniyor ? null : _kaydet,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: context.primaryColor,
                          boxShadow: [
                            BoxShadow(
                              color: context.primaryColor.withValues(
                                alpha: 0.25,
                              ),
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
                                  'Değişiklikleri Kaydet',
                                  style: AppFonts.nunito(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: context.onPrimaryColor,
                                    letterSpacing: 1,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Çıkış Yap Butonu
                    GestureDetector(
                      onTap: () => _cikisYap(context),
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.red.withValues(alpha: 0.08),
                          border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'ÇIKIŞ YAP',
                              style: AppFonts.barlowCondensed(
                                fontSize: 18,
                                color: Colors.redAccent,
                                letterSpacing: 2,
                              ),
                            ),
                          ],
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

  InputDecoration _inputDekorasyonu({
    required String label,
    required IconData ikon,
  }) {
    final focusColor = context.secondaryColor;
    return InputDecoration(
      labelText: label,
      labelStyle: AppFonts.nunito(color: context.textColor38, fontSize: 14),
      prefixIcon: Icon(ikon, color: focusColor, size: 20),
      filled: true,
      fillColor: context.cardColor,
      contentPadding: const EdgeInsets.symmetric(vertical: 18),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: context.textColor10),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: focusColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFEF5350)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFEF5350), width: 1.5),
      ),
    );
  }

  Widget _gunlukProgramKarti(String gun) {
    final aktif = _aktifGunler[gun] ?? false;
    final seciliKaslar = _seciliKasGruplari[gun] ?? [];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: aktif ? context.primaryColor.withValues(alpha: 0.15) : context.cardColor,
        border: Border.all(
          color: aktif ? context.primaryColor : context.textColor10,
          width: aktif ? 1.5 : 1.0,
        ),
        boxShadow: aktif
            ? [
                BoxShadow(
                  color: context.primaryColor.withValues(alpha: 0.15),
                  blurRadius: 10,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    aktif ? Icons.fitness_center_rounded : Icons.bedtime_rounded,
                    color: aktif ? context.secondaryColor : context.textColor30,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    gun.toUpperCase(),
                    style: AppFonts.barlowCondensed(
                      fontSize: 20,
                      letterSpacing: 1.5,
                      color: aktif ? context.textColor : context.textColor54,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    aktif ? 'ANTRENMAN' : 'DİNLENME',
                    style: AppFonts.nunito(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: aktif ? context.secondaryColor : context.textColor30,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: aktif,
                    onChanged: (val) {
                      setState(() {
                        _aktifGunler[gun] = val;
                        if (!val) {
                          _seciliKasGruplari[gun] = [];
                        } else {
                          if (_seciliKasGruplari[gun] == null || _seciliKasGruplari[gun]!.isEmpty) {
                            _seciliKasGruplari[gun] = ['Göğüs'];
                          }
                        }
                      });
                    },
                    activeThumbColor: context.primaryColor,
                    activeTrackColor: context.primaryColor.withValues(alpha: 0.3),
                    inactiveThumbColor: Colors.grey[700],
                    inactiveTrackColor: context.textColor10,
                  ),
                ],
              ),
            ],
          ),
          if (aktif) ...[
            const SizedBox(height: 12),
            Divider(color: context.textColor10, height: 1),
            const SizedBox(height: 12),
            Text(
              'ÇALIŞILACAK BÖLGELERİ SEÇİN:',
              style: AppFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: context.textColor38,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kasGruplari.map((kas) {
                final secili = seciliKaslar.contains(kas);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (secili) {
                        _seciliKasGruplari[gun]!.remove(kas);
                      } else {
                        _seciliKasGruplari[gun]!.add(kas);
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: secili
                          ? context.secondaryColor.withValues(alpha: 0.2)
                          : context.cardColor,
                      border: Border.all(
                        color: secili ? context.secondaryColor : context.textColor10,
                        width: 1,
                      ),
                      boxShadow: secili
                          ? [
                              BoxShadow(
                                color: context.secondaryColor.withValues(alpha: 0.1),
                                blurRadius: 6,
                              )
                            ]
                          : null,
                    ),
                    child: Text(
                      kas,
                      style: AppFonts.nunito(
                        fontSize: 12,
                        fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                        color: secili ? context.secondaryColor : context.textColor70,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  final List<String> _predefinedAvatars = [
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Felix',
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Aneka',
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Loki',
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Jack',
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Buster',
    'https://api.dicebear.com/7.x/pixel-art/png?seed=Gizmo',
  ];

  Future<void> _galeridenSec() async {
    final user = AuthService().currentUser;
    if (user == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 150,
        maxHeight: 150,
        imageQuality: 75,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final newPhotoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          _photoUrl = newPhotoUrl;
        });
        await _dbService.updateProfilePhoto(user.uid, newPhotoUrl);
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Fotoğraf seçilirken hata oluştu: $e')),
        );
      }
    }
  }

  void _avatarGridGoster() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'BİR AVATAR SEÇİN',
              style: AppFonts.barlowCondensed(
                fontSize: 22,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: _predefinedAvatars.length,
                itemBuilder: (context, idx) {
                  final av = _predefinedAvatars[idx];
                  return GestureDetector(
                    onTap: () async {
                      final user = AuthService().currentUser;
                      if (user == null) return;
                      setState(() {
                        _photoUrl = av;
                      });
                      Navigator.pop(ctx);
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await _dbService.updateProfilePhoto(user.uid, av);
                      } catch (e) {
                        if (mounted) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Fotoğraf güncellenirken hata oluştu: $e')),
                          );
                        }
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _photoUrl == av ? context.secondaryColor : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.network(av, fit: BoxFit.cover),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _profilResmiSec() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.white70),
              title: Text('Galeriden Seç', style: AppFonts.nunito(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _galeridenSec();
              },
            ),
            ListTile(
              leading: const Icon(Icons.face_retouching_natural_outlined, color: Colors.white70),
              title: Text('Hazır Avatar Seç', style: AppFonts.nunito(color: Colors.white)),
              onTap: () {
                Navigator.pop(ctx);
                _avatarGridGoster();
              },
            ),
            if (_photoUrl != null && _photoUrl!.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: Text('Fotoğrafı Kaldır', style: AppFonts.nunito(color: Colors.redAccent)),
                onTap: () async {
                  final user = AuthService().currentUser;
                  if (user == null) return;
                  setState(() {
                    _photoUrl = null;
                  });
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await _dbService.updateProfilePhoto(user.uid, null);
                  } catch (e) {
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(content: Text('Fotoğraf silinirken hata oluştu: $e')),
                      );
                    }
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarImage(String? photoUrl, String adSoyad, BuildContext context) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      if (photoUrl.startsWith('data:image') || !photoUrl.startsWith('http')) {
        try {
          final cleanUri = photoUrl.startsWith('data:image')
              ? photoUrl.split(',').last
              : photoUrl;
          final bytes = base64Decode(cleanUri);
          return Image.memory(
            bytes,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
          );
        } catch (e) {
          AppLogger.warn('ProfilAyarlari', 'Avatar base64 decode hatası', e);
        }
      } else {
        return Image.network(
          photoUrl,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackAvatar(adSoyad, context),
        );
      }
    }
    return _fallbackAvatar(adSoyad, context);
  }

  Widget _fallbackAvatar(String adSoyad, BuildContext context) {
    return Center(
      child: Text(
        adSoyad.isNotEmpty ? adSoyad[0].toUpperCase() : 'A',
        style: AppFonts.barlowCondensed(
          fontSize: 44,
          color: context.textColor,
        ),
      ),
    );
  }
}
