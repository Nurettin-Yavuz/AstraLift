import 'package:flutter/material.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/database_service.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';

class GeriBildirimEkrani extends StatefulWidget {
  const GeriBildirimEkrani({super.key});

  @override
  State<GeriBildirimEkrani> createState() => _GeriBildirimEkraniState();
}

class _GeriBildirimEkraniState extends State<GeriBildirimEkrani>
    with ScreenLogger {
  @override
  String get screenTag => 'GeriBildirim';

  final _formKey = GlobalKey<FormState>();
  final _mesajKontrolcu = TextEditingController();
  final _mesajFocusNode = FocusNode();
  final _dbService = DatabaseService();

  String _seciliTip = 'Dilek';
  bool _yukleniyor = false;

  final List<_GeriBildirimTipi> _tipler = const [
    _GeriBildirimTipi(
      label: 'Dilek',
      icon: Icons.stars_rounded,
      description: 'Uygulamada görmek istediğiniz yeni özellikler.',
    ),
    _GeriBildirimTipi(
      label: 'Şikayet',
      icon: Icons.report_problem_rounded,
      description: 'Deneyiminizi olumsuz etkileyen sorunlar.',
    ),
    _GeriBildirimTipi(
      label: 'Öneri',
      icon: Icons.lightbulb_rounded,
      description: 'Uygulamayı geliştirecek yaratıcı fikirleriniz.',
    ),
    _GeriBildirimTipi(
      label: 'Hata Bildirimi',
      icon: Icons.bug_report_rounded,
      description: 'Teknik aksaklıklar, çökme ve hatalar.',
    ),
  ];

  Color _tipRengi(BuildContext context, String label) {
    switch (label) {
      case 'Dilek':
        return context.secondaryColor;
      case 'Şikayet':
        return context.dangerColor;
      case 'Öneri':
        return context.warningColor;
      case 'Hata Bildirimi':
        return context.primaryColor;
      default:
        return context.secondaryColor;
    }
  }

  @override
  void dispose() {
    _mesajKontrolcu.dispose();
    _mesajFocusNode.dispose();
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
          backgroundColor: context.dangerColor,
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
      if (!mounted) return;

      _mesajKontrolcu.clear();
      _basariDialoguGoster();
    } catch (e, st) {
      AppLogger.error('GeriBildirim', 'Gönderim hatası', e, st);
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

  void _basariDialoguGoster() {
    final activeColor = _tipRengi(context, _seciliTip);
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Basari',
      transitionDuration: AppDurations.normal,
      pageBuilder: (context, anim1, anim2) => const SizedBox.shrink(),
      transitionBuilder: (context, anim1, anim2, child) {
        final scale = CurvedAnimation(
          parent: anim1,
          curve: AppDurations.enterCurve,
        ).value;
        return Transform.scale(
          scale: scale.clamp(0.85, 1.0),
          child: AlertDialog(
            backgroundColor: context.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.xlBorder,
              side: BorderSide(
                color: activeColor.withValues(alpha: 0.35),
                width: AppColors.hairlineBorderWidth,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: activeColor,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: activeColor,
                    size: 34,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'ALINDI',
                  style: AppFonts.barlowCondensed(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.8,
                    color: context.textColor,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Geri bildiriminiz başarıyla iletildi. AstraLift\'i geliştirmemize yardımcı olduğunuz için teşekkür ederiz.',
                  textAlign: TextAlign.center,
                  style: AppFonts.nunito(
                    fontSize: 14,
                    color: context.mutedTextColor,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'ANA SAYFAYA DÖN',
                  isFullWidth: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(this.context).pop();
                  },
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
    final activeColor = _tipRengi(context, _seciliTip);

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
          'DİLEK & ŞİKAYET KUTUSU',
          style: AppFonts.barlowCondensed(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.textColor,
            letterSpacing: 1.6,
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
                const AppSectionHeader(
                  title: 'GERİ BİLDİRİM TÜRÜ SEÇİN',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                // 2x2 duyarli kart izgarasi (IntrinsicHeight ile sifir tasma)
                Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _tipKarti(_tipler[0])),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: _tipKarti(_tipler[1])),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _tipKarti(_tipler[2])),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: _tipKarti(_tipler[3])),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                const AppSectionHeader(
                  title: 'MESAJINIZ',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),

                AppTextField(
                  controller: _mesajKontrolcu,
                  focusNode: _mesajFocusNode,
                  hint: 'Lütfen detayları buraya yazın...',
                  maxLines: 7,
                  minLines: 5,
                  maxLength: 1000,
                  keyboardType: TextInputType.multiline,
                  focusedBorderColor: activeColor,
                  radius: AppRadius.lg,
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
                const SizedBox(height: AppSpacing.xl),

                AppButton(
                  label: 'GERİ BİLDİRİM GÖNDER',
                  isLoading: _yukleniyor,
                  isFullWidth: true,
                  onPressed: _yukleniyor ? null : _gonder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tipKarti(_GeriBildirimTipi tip) {
    final color = _tipRengi(context, tip.label);
    final isSelected = _seciliTip == tip.label;

    return AppCard(
      onTap: () => setState(() => _seciliTip = tip.label),
      radius: AppRadius.lg,
      padding: const EdgeInsets.all(AppSpacing.md),
      backgroundColor: isSelected
          ? color.withValues(alpha: 0.08)
          : context.cardColor,
      borderColor: isSelected ? color : context.surfaceBorderColor,
      borderWidth: isSelected ? 1.5 : AppColors.hairlineBorderWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                tip.icon,
                color: isSelected ? color : context.mutedTextColor,
                size: 22,
              ),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? color : Colors.transparent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tip.label.toUpperCase(),
                style: AppFonts.barlowCondensed(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? context.textColor : context.textColor70,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tip.description,
                style: AppFonts.nunito(
                  fontSize: 11,
                  color: context.mutedTextColor,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GeriBildirimTipi {
  const _GeriBildirimTipi({
    required this.label,
    required this.icon,
    required this.description,
  });

  final String label;
  final IconData icon;
  final String description;
}
