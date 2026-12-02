import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import '../../core/services/auth_service.dart';
import '../../core/security/input_validator.dart';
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
  final _displayNameFocusNode = FocusNode();
  final _boyFocusNode = FocusNode();
  final _kiloFocusNode = FocusNode();
  final _dbService = DatabaseService();
  String? _photoUrl;

  bool _yukleniyor = false;
  bool _bildirimlerAcik = true;

  final List<String> _gunler = const [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  final List<String> _kasGruplari = const [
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

  int get _aktifGunSayisi =>
      _aktifGunler.values.where((active) => active).length;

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

    for (final gun in _gunler) {
      final kaslar = widget.profile?.antrenmanProgrami[gun] ?? [];
      _aktifGunler[gun] = kaslar.isNotEmpty;
      _seciliKasGruplari[gun] = List<String>.from(kaslar);
    }

    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bildirimlerAcik = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  Future<void> _saveNotificationPreference(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    if (!mounted) return;
    setState(() {
      _bildirimlerAcik = value;
    });
  }

  @override
  void dispose() {
    _displayNameKontrolcu.dispose();
    _boyKontrolcu.dispose();
    _kiloKontrolcu.dispose();
    _displayNameFocusNode.dispose();
    _boyFocusNode.dispose();
    _kiloFocusNode.dispose();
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
          backgroundColor: context.dangerColor,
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
        for (final gun in _gunler) {
          if (_aktifGunler[gun] == true) {
            programToSave[gun] = _seciliKasGruplari[gun] ?? [];
          } else {
            programToSave[gun] = [];
          }
        }

        if (user.displayName != adSoyad) {
          await user.updateDisplayName(adSoyad);
          if (!mounted) return;
          await user.reload();
          if (!mounted) return;
        }

        await _dbService.updateProfile(
          uid: user.uid,
          displayName: adSoyad,
          boy: boy,
          kilo: kilo,
          sporGunu: _aktifGunSayisi,
          antrenmanProgrami: programToSave,
          photoUrl: _photoUrl,
        );
        if (!mounted) return;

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
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profil başarıyla güncellendi.',
              style: AppFonts.nunito(color: Colors.white),
            ),
            backgroundColor: context.successColor,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppFailure.fromException(e).message,
            style: AppFonts.nunito(color: Colors.white),
          ),
          backgroundColor: context.dangerColor,
        ),
      );
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  Future<void> _cikisYap(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlBorder),
        title: Text(
          'Çıkış Yap',
          style: AppFonts.barlowCondensed(
            fontSize: 24,
            color: context.textColor,
            letterSpacing: 1,
          ),
        ),
        content: Text(
          'Hesabından çıkmak istediğine emin misin?',
          style: AppFonts.nunito(fontSize: 14, color: context.mutedTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'İPTAL',
              style: AppFonts.nunito(
                color: context.mutedTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'ÇIKIŞ',
              style: AppFonts.nunito(
                color: context.dangerColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (confirm == true) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GirisEkrani()),
        (route) => false,
      );
      AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: context.scaffoldBackgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: context.secondaryColor),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.textColor,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'PROFİL AYARLARI',
          style: AppFonts.barlowCondensed(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.textColor,
            letterSpacing: 1.8,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profil fotografi alani
                Center(
                  child: Stack(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.cardColor,
                          border: Border.all(
                            color: context.secondaryColor.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: ClipOval(
                            child: _buildAvatarImage(
                              _photoUrl,
                              _displayNameKontrolcu.text,
                              context,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Material(
                          color: context.secondaryColor,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _profilResmiSec,
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.scaffoldBackgroundColor,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                color: context.scaffoldBackgroundColor,
                                size: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'KİŞİSEL BİLGİLER',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                AppCard(
                  radius: AppRadius.xl,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      AppTextField(
                        controller: _displayNameKontrolcu,
                        focusNode: _displayNameFocusNode,
                        label: 'Ad Soyad',
                        textInputAction: TextInputAction.next,
                        fillColor: context.surfaceElevatedColor,
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: context.secondaryColor,
                          size: 20,
                        ),
                        onFieldSubmitted: (_) {
                          FocusScope.of(context).requestFocus(_boyFocusNode);
                        },
                        validator: InputValidator.validateDisplayName,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _boyKontrolcu,
                              focusNode: _boyFocusNode,
                              label: 'Boy (cm)',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.next,
                              fillColor: context.surfaceElevatedColor,
                              prefixIcon: Icon(
                                Icons.height_rounded,
                                color: context.secondaryColor,
                                size: 20,
                              ),
                              onFieldSubmitted: (_) {
                                FocusScope.of(context)
                                    .requestFocus(_kiloFocusNode);
                              },
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Gerekli.';
                                }
                                final boyVal = double.tryParse(
                                  value.replaceAll(',', '.'),
                                );
                                if (boyVal == null ||
                                    boyVal < 100 ||
                                    boyVal > 250) {
                                  return 'Geçersiz.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: AppTextField(
                              controller: _kiloKontrolcu,
                              focusNode: _kiloFocusNode,
                              label: 'Kilo (kg)',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.done,
                              fillColor: context.surfaceElevatedColor,
                              prefixIcon: Icon(
                                Icons.monitor_weight_outlined,
                                color: context.secondaryColor,
                                size: 20,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Gerekli.';
                                }
                                final kiloVal = double.tryParse(
                                  value.replaceAll(',', '.'),
                                );
                                if (kiloVal == null ||
                                    kiloVal < 30 ||
                                    kiloVal > 350) {
                                  return 'Geçersiz.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'BİLDİRİM TERCİHLERİ',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                AppCard(
                  radius: AppRadius.lg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _bildirimlerAcik
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_off_rounded,
                        color: _bildirimlerAcik
                            ? context.secondaryColor
                            : context.mutedTextColor,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Motivasyon Bildirimleri',
                          style: AppFonts.nunito(
                            color: context.textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Switch(
                        value: _bildirimlerAcik,
                        onChanged: _saveNotificationPreference,
                        activeThumbColor: context.secondaryColor,
                        activeTrackColor:
                            context.secondaryColor.withValues(alpha: 0.3),
                        inactiveThumbColor: context.mutedTextColor,
                        inactiveTrackColor: context.surfaceElevatedColor,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'TEMA AYARLARI',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                AppCard(
                  radius: AppRadius.lg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ThemeManager.instance.themeMode == ThemeMode.dark
                            ? Icons.dark_mode_rounded
                            : ThemeManager.instance.themeMode == ThemeMode.light
                                ? Icons.light_mode_rounded
                                : Icons.brightness_auto_rounded,
                        color: context.secondaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'Uygulama Teması',
                          style: AppFonts.nunito(
                            color: context.textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      DropdownButton<ThemeMode>(
                        value: ThemeManager.instance.themeMode,
                        dropdownColor: context.cardColor,
                        underline: const SizedBox(),
                        icon: Icon(
                          Icons.arrow_drop_down_rounded,
                          color: context.mutedTextColor,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text(
                              'Koyu Tema',
                              style: AppFonts.nunito(
                                color: context.textColor,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text(
                              'Açık Tema',
                              style: AppFonts.nunito(
                                color: context.textColor,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text(
                              'Sistem Teması',
                              style: AppFonts.nunito(
                                color: context.textColor,
                                fontSize: 14,
                              ),
                            ),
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
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'HAFTALIK ANTRENMAN PROGRAMI',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                ..._gunler.map((gun) => _gunlukProgramKarti(gun)),
                const SizedBox(height: AppSpacing.sm),

                AppCard(
                  radius: AppRadius.lg,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.md,
                    horizontal: AppSpacing.lg,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Haftalık Toplam Spor Günü',
                          style: AppFonts.nunito(
                            fontSize: 14,
                            color: context.textColor70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '$_aktifGunSayisi Gün',
                        style: AppFonts.barlowCondensed(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: context.secondaryColor,
                          letterSpacing: 1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                AppButton(
                  label: 'Değişiklikleri Kaydet',
                  isLoading: _yukleniyor,
                  isFullWidth: true,
                  onPressed: _yukleniyor ? null : _kaydet,
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'ÇIKIŞ YAP',
                  variant: AppButtonVariant.destructive,
                  icon: Icons.logout_rounded,
                  isFullWidth: true,
                  onPressed: () => _cikisYap(context),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _gunlukProgramKarti(String gun) {
    final aktif = _aktifGunler[gun] ?? false;
    final seciliKaslar = _seciliKasGruplari[gun] ?? [];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        radius: AppRadius.lg,
        padding: const EdgeInsets.all(AppSpacing.lg),
        backgroundColor: aktif
            ? context.primaryColor.withValues(alpha: 0.08)
            : context.cardColor,
        borderColor: aktif
            ? context.primaryColor.withValues(alpha: 0.55)
            : context.surfaceBorderColor,
        borderWidth: aktif ? 1.5 : AppColors.hairlineBorderWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: aktif
                        ? context.secondaryColor
                        : context.mutedTextColor.withValues(alpha: 0.4),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    gun.toUpperCase(),
                    style: AppFonts.barlowCondensed(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: aktif
                          ? context.textColor
                          : context.mutedTextColor,
                    ),
                  ),
                ),
                Text(
                  aktif ? 'ANTRENMAN' : 'DİNLENME',
                  style: AppFonts.nunito(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: aktif
                        ? context.secondaryColor
                        : context.mutedTextColor,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Switch(
                  value: aktif,
                  onChanged: (val) {
                    setState(() {
                      _aktifGunler[gun] = val;
                      if (!val) {
                        _seciliKasGruplari[gun] = [];
                      } else if (_seciliKasGruplari[gun] == null ||
                          _seciliKasGruplari[gun]!.isEmpty) {
                        _seciliKasGruplari[gun] = ['Göğüs'];
                      }
                    });
                  },
                  activeThumbColor: context.primaryColor,
                  activeTrackColor: context.primaryColor.withValues(alpha: 0.3),
                  inactiveThumbColor: context.mutedTextColor,
                  inactiveTrackColor: context.surfaceElevatedColor,
                ),
              ],
            ),
            if (aktif) ...[
              const SizedBox(height: AppSpacing.md),
              Divider(color: context.dividerColor, height: 1),
              const SizedBox(height: AppSpacing.md),
              Text(
                'ÇALIŞILACAK BÖLGELER',
                style: AppFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.mutedTextColor,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: _kasGruplari.map((kas) {
                  final secili = seciliKaslar.contains(kas);
                  return Material(
                    color: Colors.transparent,
                    borderRadius: AppRadius.pillBorder,
                    child: InkWell(
                      borderRadius: AppRadius.pillBorder,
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
                        duration: AppDurations.fast,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.pillBorder,
                          color: secili
                              ? context.secondaryColor.withValues(alpha: 0.16)
                              : context.surfaceElevatedColor,
                          border: Border.all(
                            color: secili
                                ? context.secondaryColor
                                : context.surfaceBorderColor,
                            width: AppColors.hairlineBorderWidth,
                          ),
                        ),
                        child: Text(
                          kas,
                          style: AppFonts.nunito(
                            fontSize: 12,
                            fontWeight:
                                secili ? FontWeight.w700 : FontWeight.w500,
                            color: secili
                                ? context.secondaryColor
                                : context.textColor70,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  final List<String> _predefinedAvatars = const [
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
    final dangerColor = context.dangerColor;
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 150,
        maxHeight: 150,
        imageQuality: 75,
      );
      if (!mounted) return;
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (!mounted) return;
        final newPhotoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          _photoUrl = newPhotoUrl;
        });
        await _dbService.updateProfilePhoto(user.uid, newPhotoUrl);
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppFailure.fromException(e).message),
          backgroundColor: dangerColor,
        ),
      );
    }
  }

  void _avatarGridGoster() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'BİR AVATAR SEÇİN',
                style: AppFonts.barlowCondensed(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: context.textColor,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 180,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: AppSpacing.lg,
                    mainAxisSpacing: AppSpacing.lg,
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
                        final messenger = ScaffoldMessenger.of(this.context);
                        final dangerColor = this.context.dangerColor;
                        try {
                          await _dbService.updateProfilePhoto(user.uid, av);
                        } catch (e) {
                          if (!mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(AppFailure.fromException(e).message),
                              backgroundColor: dangerColor,
                            ),
                          );
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _photoUrl == av
                                ? context.secondaryColor
                                : context.surfaceBorderColor,
                            width: _photoUrl == av ? 2.5 : 1,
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
      ),
    );
  }

  void _profilResmiSec() {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: context.textColor70,
              ),
              title: Text(
                'Galeriden Seç',
                style: AppFonts.nunito(color: context.textColor),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _galeridenSec();
              },
            ),
            ListTile(
              leading: Icon(
                Icons.face_retouching_natural_outlined,
                color: context.textColor70,
              ),
              title: Text(
                'Hazır Avatar Seç',
                style: AppFonts.nunito(color: context.textColor),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _avatarGridGoster();
              },
            ),
            if (_photoUrl != null && _photoUrl!.isNotEmpty)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: context.dangerColor,
                ),
                title: Text(
                  'Fotoğrafı Kaldır',
                  style: AppFonts.nunito(color: context.dangerColor),
                ),
                onTap: () async {
                  final user = AuthService().currentUser;
                  if (user == null) return;
                  setState(() {
                    _photoUrl = null;
                  });
                  Navigator.pop(ctx);
                  final messenger = ScaffoldMessenger.of(context);
                  final dangerColor = context.dangerColor;
                  try {
                    await _dbService.updateProfilePhoto(user.uid, null);
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(AppFailure.fromException(e).message),
                        backgroundColor: dangerColor,
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarImage(
    String? photoUrl,
    String adSoyad,
    BuildContext context,
  ) {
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
          errorBuilder: (context, error, stackTrace) =>
              _fallbackAvatar(adSoyad, context),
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
          fontSize: 42,
          color: context.textColor,
        ),
      ),
    );
  }
}
