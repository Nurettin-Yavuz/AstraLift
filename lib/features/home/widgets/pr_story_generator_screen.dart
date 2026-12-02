import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/services/rank_service.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/utils/app_logger.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum StoryTheme {
  cyberpunk('CYBERPUNK MORU', Color(0xFFAB47BC), [Color(0xFFE040FB), Color(0xFF7B1FA2)]),
  neonBlue('NEON MAVİSİ', Color(0xFF00E5FF), [Color(0xFF00E5FF), Color(0xFF0288D1)]),
  crimsonRed('ATEŞ KIRMIZISI', Color(0xFFE11D48), [Color(0xFFFF3366), Color(0xFF990033)]),
  goldenAstra('ALTIN ASTRA', Color(0xFFFFD600), [Color(0xFFFFD600), Color(0xFFFF8F00)]);

  final String name;
  final Color primaryColor;
  final List<Color> gradientColors;
  const StoryTheme(this.name, this.primaryColor, this.gradientColors);
}

class PrStoryGeneratorScreen extends StatefulWidget {
  final String hareketAdi;
  final double prKilo;
  final String userDisplayName;
  final String userRank;
  final String? userPhotoUrl;
  final bool isRankShare;

  const PrStoryGeneratorScreen({
    super.key,
    required this.hareketAdi,
    required this.prKilo,
    required this.userDisplayName,
    required this.userRank,
    this.userPhotoUrl,
    this.isRankShare = false,
  });

  @override
  State<PrStoryGeneratorScreen> createState() => _PrStoryGeneratorScreenState();
}

class _PrStoryGeneratorScreenState extends State<PrStoryGeneratorScreen> {
  final GlobalKey _repaintBoundaryKey = GlobalKey();
  StoryTheme _currentTheme = StoryTheme.cyberpunk;
  bool _showRank = true;
  bool _showLogo = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    if (widget.isRankShare) {
      final r = widget.userRank.toLowerCase();
      if (r.contains('diamond')) {
        _currentTheme = StoryTheme.neonBlue;
      } else if (r.contains('gold') || r.contains('astra')) {
        _currentTheme = StoryTheme.goldenAstra;
      } else if (r.contains('nova')) {
        _currentTheme = StoryTheme.cyberpunk;
      } else if (r.contains('silver') || r.contains('bronze')) {
        _currentTheme = StoryTheme.neonBlue;
      }
    }
  }

  Future<void> _shareCard() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;

      final renderObject = _repaintBoundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw const StorageFailure(
          'Kart görüntüsü oluşturulamadı. Lütfen tekrar deneyin.',
        );
      }

      final image = await renderObject.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();
      if (bytes == null) {
        throw const StorageFailure(
          'Kart görseli dışa aktarılamadı. Lütfen tekrar deneyin.',
        );
      }

      final tempDir = await getTemporaryDirectory();
      final file =
          await File('${tempDir.path}/astralift_pr_share.png').create();
      await file.writeAsBytes(bytes);
      if (!mounted) return;

      final xFile = XFile(file.path);
      final shareText = widget.isRankShare
          ? 'AstraLift ile yeni bir rütbeye ulastim! #AstraLift'
          : 'AstraLift ile yeni bir rekor kirdim! #AstraLift';

      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: shareText,
        ),
      );
    } catch (e, st) {
      AppLogger.error('PRStory', 'Paylaşım kartı oluşturma hatası', e, st);
      if (!mounted) return;
      final failure = AppFailure.fromException(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: context.dangerColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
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
          AppLogger.warn('PRStory', 'Avatar base64 decode hatası', e);
        }
      } else {
        return Image.network(
          photoUrl,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _fallbackAvatar(adSoyad),
        );
      }
    }
    return _fallbackAvatar(adSoyad);
  }

  Widget _fallbackAvatar(String adSoyad) {
    return Center(
      child: Text(
        adSoyad.isNotEmpty ? adSoyad[0].toUpperCase() : 'A',
        style: AppFonts.barlowCondensed(
          fontSize: 32,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kiloStr = widget.prKilo == widget.prKilo.toInt()
        ? '${widget.prKilo.toInt()} KG'
        : '${widget.prKilo} KG';

    return Scaffold(
      backgroundColor: context.scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.textColor,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isRankShare ? 'RÜTBE KARTI OLUŞTUR' : 'HİKAYE KARTI OLUŞTUR',
          style: AppFonts.barlowCondensed(
            fontSize: 22,
            color: context.textColor,
            letterSpacing: 1.8,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            MediaQuery.of(context).padding.bottom + AppSpacing.xxl,
          ),
          child: Column(
            children: [
              // --- CARD PREVIEW AREA (9:16 dark story canvas) ---
              Center(
                child: RepaintBoundary(
                  key: _repaintBoundaryKey,
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: Container(
                      clipBehavior: ui.Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFF060608),
                        borderRadius: AppRadius.xxlBorder,
                        border: Border.all(
                          color: _currentTheme.primaryColor
                              .withValues(alpha: 0.2),
                          width: AppColors.hairlineBorderWidth,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: -100,
                            right: -100,
                            child: Container(
                              width: 350,
                              height: 350,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    _currentTheme.primaryColor
                                        .withValues(alpha: 0.18),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 120,
                            left: -120,
                            child: Container(
                              width: 400,
                              height: 400,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    _currentTheme.gradientColors.last
                                        .withValues(alpha: 0.14),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: Container(
                              margin: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.lgBorder,
                                border: Border.all(
                                  color: _currentTheme.primaryColor
                                      .withValues(alpha: 0.12),
                                  width: AppColors.hairlineBorderWidth,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.xxl),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  children: [
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      widget.isRankShare
                                          ? 'A S T R A L I F T  ·  R A N K'
                                          : 'A S T R A L I F T  ·  P R',
                                      textAlign: TextAlign.center,
                                      style: AppFonts.barlowCondensed(
                                        fontSize: 14,
                                        color: _currentTheme.primaryColor,
                                        letterSpacing: 4,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      widget.isRankShare
                                          ? 'YENİ SEVİYE ULAŞILDI'
                                          : 'YENİ KİŞİSEL REKOR',
                                      style: AppFonts.nunito(
                                        fontSize: 10,
                                        color: Colors.white38,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors:
                                                  RankService.getRankGradient(
                                                widget.userRank,
                                              ),
                                            ),
                                          ),
                                          child: Container(
                                            margin: const EdgeInsets.all(2),
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF060608),
                                            ),
                                            child: ClipOval(
                                              child: _buildAvatarImage(
                                                widget.userPhotoUrl,
                                                widget.userDisplayName,
                                                context,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.md),
                                        Flexible(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                widget.userDisplayName
                                                    .toUpperCase(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppFonts.nunito(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white,
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                              if (_showRank)
                                                Text(
                                                  widget.userRank.toUpperCase(),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      AppFonts.barlowCondensed(
                                                    fontSize: 11,
                                                    color: RankService
                                                        .getRankColor(
                                                      widget.userRank,
                                                    ),
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.xxl),
                                    Text(
                                      widget.isRankShare
                                          ? 'SEZON RÜTBESİ'
                                          : widget.hareketAdi.toUpperCase(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppFonts.barlowCondensed(
                                        fontSize: widget.isRankShare ? 20 : 26,
                                        color: Colors.white70,
                                        letterSpacing: 2.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Text(
                                          widget.isRankShare
                                              ? widget.userRank.toUpperCase()
                                              : kiloStr,
                                          style: AppFonts.barlowCondensed(
                                            fontSize: widget.isRankShare
                                                ? (widget.userRank.length > 8
                                                    ? 44.0
                                                    : 56.0)
                                                : 72.0,
                                            color: _currentTheme.primaryColor
                                                .withValues(alpha: 0.15),
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        Text(
                                          widget.isRankShare
                                              ? widget.userRank.toUpperCase()
                                              : kiloStr,
                                          style: AppFonts.barlowCondensed(
                                            fontSize: widget.isRankShare
                                                ? (widget.userRank.length > 8
                                                    ? 42.0
                                                    : 54.0)
                                                : 70.0,
                                            color: Colors.white,
                                            letterSpacing: 2,
                                            shadows: [
                                              Shadow(
                                                color: _currentTheme
                                                    .primaryColor
                                                    .withValues(alpha: 0.7),
                                                blurRadius: 20,
                                              ),
                                            ],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                    if (widget.isRankShare &&
                                        widget.prKilo > 0) ...[
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        'TOPLAM HACİM: ${RankService.formatVolume(widget.prKilo)}',
                                        style: AppFonts.barlowCondensed(
                                          fontSize: 14,
                                          color: _currentTheme.primaryColor,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                Column(
                                  children: [
                                    if (_showLogo) ...[
                                      Text(
                                        'PER ASPERA AD ASTRA',
                                        style: AppFonts.barlowCondensed(
                                          fontSize: 12,
                                          color: Colors.white30,
                                          letterSpacing: 3,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                    ],
                                    Text(
                                      'A S T R A L I F T . A P P',
                                      style: AppFonts.nunito(
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                        color: _currentTheme.primaryColor
                                            .withValues(alpha: 0.5),
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // --- CUSTOMIZATION PANEL ---
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppSectionHeader(
                      title: 'NEON PARILTI RENGİ',
                      isUppercase: true,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 44,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: StoryTheme.values.length,
                        itemBuilder: (ctx, i) {
                          final t = StoryTheme.values[i];
                          final secili = _currentTheme == t;
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _currentTheme = t);
                            },
                            child: AnimatedContainer(
                              duration: AppDurations.fast,
                              margin: const EdgeInsets.only(right: AppSpacing.sm),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.mdBorder,
                                color: secili
                                    ? t.primaryColor.withValues(alpha: 0.14)
                                    : context.surfaceElevatedColor,
                                border: Border.all(
                                  color: secili
                                      ? t.primaryColor
                                      : context.surfaceBorderColor,
                                  width: secili
                                      ? 1.5
                                      : AppColors.hairlineBorderWidth,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  t.name.split(' ').last,
                                  style: AppFonts.nunito(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: secili
                                        ? t.primaryColor
                                        : context.mutedTextColor,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Divider(color: context.dividerColor, height: 1),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Rütbemi Göster',
                            style: AppFonts.nunito(
                              fontSize: 13,
                              color: context.textColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Switch(
                          value: _showRank,
                          onChanged: (val) => setState(() => _showRank = val),
                          activeThumbColor: _currentTheme.primaryColor,
                          activeTrackColor:
                              _currentTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Mottoyu Göster',
                            style: AppFonts.nunito(
                              fontSize: 13,
                              color: context.textColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Switch(
                          value: _showLogo,
                          onChanged: (val) => setState(() => _showLogo = val),
                          activeThumbColor: _currentTheme.primaryColor,
                          activeTrackColor:
                              _currentTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // --- SHARE BUTTON ---
              AppButton(
                label: 'Hikayede Paylaş',
                icon: Icons.share_rounded,
                variant: AppButtonVariant.primary,
                isFullWidth: true,
                isLoading: _isExporting,
                minHeight: 54,
                onPressed: _isExporting ? null : _shareCard,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
