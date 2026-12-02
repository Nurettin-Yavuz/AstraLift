import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/database_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/models/user_profile.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import '../home/home_screen.dart';

class ProfilTamamlamaEkrani extends StatefulWidget {
  const ProfilTamamlamaEkrani({super.key});

  @override
  State<ProfilTamamlamaEkrani> createState() => _ProfilTamamlamaEkraniState();
}

class _ProfilTamamlamaEkraniState extends State<ProfilTamamlamaEkrani>
    with ScreenLogger {
  @override
  String get screenTag => 'ProfilTamamlama';

  final _formKey = GlobalKey<FormState>();
  final _boyKontrolcu = TextEditingController();
  final _kiloKontrolcu = TextEditingController();
  final _boyFocusNode = FocusNode();
  final _kiloFocusNode = FocusNode();
  final _dbService = DatabaseService();
  String? _photoUrl;

  bool _yukleniyor = false;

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

  late final Map<String, bool> _aktifGunler = {
    'Pazartesi': true,
    'Salı': false,
    'Çarşamba': true,
    'Perşembe': false,
    'Cuma': true,
    'Cumartesi': false,
    'Pazar': false,
  };

  late final Map<String, List<String>> _seciliKasGruplari = {
    'Pazartesi': ['Göğüs', 'Triceps', 'Omuz'],
    'Salı': [],
    'Çarşamba': ['Sırt', 'Biceps', 'Karın'],
    'Perşembe': [],
    'Cuma': ['Bacak', 'Kardiyo'],
    'Cumartesi': [],
    'Pazar': [],
  };

  int get _aktifGunSayisi =>
      _aktifGunler.values.where((active) => active).length;

  @override
  void dispose() {
    _boyKontrolcu.dispose();
    _kiloKontrolcu.dispose();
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
        final boy = double.parse(_boyKontrolcu.text.replaceAll(',', '.'));
        final kilo = double.parse(_kiloKontrolcu.text.replaceAll(',', '.'));

        final programToSave = <String, List<String>>{};
        for (final gun in _gunler) {
          if (_aktifGunler[gun] == true) {
            programToSave[gun] = _seciliKasGruplari[gun] ?? [];
          } else {
            programToSave[gun] = [];
          }
        }

        final updatedProfile = UserProfile(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName ?? 'Sporcu',
          boy: boy,
          kilo: kilo,
          sporGunu: _aktifGunSayisi,
          isProfileCompleted: true,
          antrenmanProgrami: programToSave,
          photoUrl: _photoUrl,
        );

        await _dbService.completeProfile(
          uid: user.uid,
          boy: boy,
          kilo: kilo,
          sporGunu: _aktifGunSayisi,
          antrenmanProgrami: programToSave,
          email: user.email,
          displayName: user.displayName,
          photoUrl: _photoUrl,
        );
        if (!mounted) return;

        try {
          await NotificationService().requestPermissions();
          await NotificationService().refreshWorkoutNotifications(updatedProfile);
          Future.delayed(const Duration(seconds: 3), () {
            NotificationService().showInstantTestNotification();
          });
        } catch (notifErr) {
          AppLogger.warn(
            'ProfilTamamlama',
            'Bildirim kurulum hatası',
            notifErr,
          );
        }

        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const AnaEkran()),
          (route) => false,
        );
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

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'ARENAYA ADIM AT',
                  style: AppFonts.barlowCondensed(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Rütbeni ve gücünü belirlemek için profil bilgilerini doldur.',
                  style: AppFonts.nunito(
                    fontSize: 14,
                    color: context.mutedTextColor,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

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
                              user?.displayName ?? 'Sporcu',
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
                                Icons.add_a_photo_rounded,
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
                  title: 'FİZİKSEL BİLGİLER',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                AppCard(
                  radius: AppRadius.xl,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: _boyKontrolcu,
                          focusNode: _boyFocusNode,
                          label: 'Boy (cm)',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          fillColor: context.surfaceElevatedColor,
                          focusedBorderColor: context.primaryColor,
                          prefixIcon: Icon(
                            Icons.height_rounded,
                            color: context.primaryColor,
                            size: 20,
                          ),
                          onFieldSubmitted: (_) {
                            FocusScope.of(context).requestFocus(_kiloFocusNode);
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
                              return 'Geçersiz boy.';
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
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.done,
                          fillColor: context.surfaceElevatedColor,
                          focusedBorderColor: context.primaryColor,
                          prefixIcon: Icon(
                            Icons.monitor_weight_outlined,
                            color: context.primaryColor,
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
                              return 'Geçersiz kilo.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'HAFTALIK ANTRENMAN PROGRAMIN',
                  subtitle:
                      'Antrenman günlerini aktif et ve çalışacağın kas gruplarını seç.',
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
                  label: 'KAYDET VE BAŞLA',
                  isLoading: _yukleniyor,
                  isFullWidth: true,
                  onPressed: _yukleniyor ? null : _kaydet,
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
        setState(() {
          _photoUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppFailure.fromException(e).message),
          backgroundColor: context.dangerColor,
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
                      onTap: () {
                        setState(() {
                          _photoUrl = av;
                        });
                        Navigator.pop(ctx);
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
                onTap: () {
                  setState(() {
                    _photoUrl = null;
                  });
                  Navigator.pop(ctx);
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
          AppLogger.warn('ProfilTamamlama', 'Avatar base64 decode hatası', e);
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
