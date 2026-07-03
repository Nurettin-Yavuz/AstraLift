import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/utils/app_logger.dart';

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
      // Small delay to ensure the widget is fully rendered
      await Future.delayed(const Duration(milliseconds: 100));

      final boundary = _repaintBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception("Render boundary not found");

      final image = await boundary.toImage(pixelRatio: 3.0); // 3x for high-quality resolution (Stories look clean)
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = byteData?.buffer.asUint8List();

      if (bytes != null) {
        final tempDir = await getTemporaryDirectory();
        final file = await File('${tempDir.path}/astralift_pr_share.png').create();
        await file.writeAsBytes(bytes);

        final xFile = XFile(file.path);
        final shareText = widget.isRankShare
            ? 'AstraLift ile yeni bir rütbeye ulaştım! ⚡ #AstraLift'
            : 'AstraLift ile yeni bir rekor kırdım! ⚡ #AstraLift';

        await SharePlus.instance.share(
          ShareParams(
            files: [xFile],
            text: shareText,
          ),
        );
      }
    } catch (e) {
      AppLogger.error('PRStory', 'Paylaşım kartı oluşturma hatası', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kart paylaşılırken bir hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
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
          AppLogger.warn('PRStory', 'Avatar base64 decode hatası', e);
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
      backgroundColor: const Color(0xFF09090B),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.isRankShare ? 'RÜTBE KARTI OLUŞTUR' : 'HİKAYE KARTI OLUŞTUR',
          style: AppFonts.barlowCondensed(
            fontSize: 22,
            color: Colors.white,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              // --- CARD PREVIEW AREA ---
              Center(
                child: RepaintBoundary(
                  key: _repaintBoundaryKey,
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: Container(
                      clipBehavior: ui.Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: const Color(0xFF060608),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: _currentTheme.primaryColor.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Glow 1: Top Right (Primary)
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
                                    _currentTheme.primaryColor.withValues(alpha: 0.18),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Glow 2: Center (Secondary)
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
                                    _currentTheme.gradientColors.last.withValues(alpha: 0.14),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Border framing line inside card
                          Positioned.fill(
                            child: Container(
                              margin: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _currentTheme.primaryColor.withValues(alpha: 0.12),
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                          // Content Column
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Top Header
                                Column(
                                  children: [
                                    const SizedBox(height: 12),
                                    Text(
                                      widget.isRankShare
                                          ? 'A S T R A L I F T  •  R A N K'
                                          : 'A S T R A L I F T  •  P R',
                                      style: AppFonts.barlowCondensed(
                                        fontSize: 14,
                                        color: _currentTheme.primaryColor,
                                        letterSpacing: 4,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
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
                                // Middle content (Workout & Name)
                                Column(
                                  children: [
                                    // User Avatar & Rank Name
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(
                                              colors: RankService.getRankGradient(widget.userRank),
                                            ),
                                          ),
                                          child: Container(
                                            margin: const EdgeInsets.all(2),
                                            decoration: const BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(0xFF060608),
                                            ),
                                            child: ClipOval(
                                              child: _buildAvatarImage(widget.userPhotoUrl, widget.userDisplayName, context),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              widget.userDisplayName.toUpperCase(),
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
                                                style: AppFonts.barlowCondensed(
                                                  fontSize: 11,
                                                  color: RankService.getRankColor(widget.userRank),
                                                  letterSpacing: 1,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 32),
                                    // Exercise Name / Category Label
                                    Text(
                                      widget.isRankShare
                                          ? 'SEZON RÜTBESİ'
                                          : widget.hareketAdi.toUpperCase(),
                                      style: AppFonts.barlowCondensed(
                                        fontSize: widget.isRankShare ? 20 : 26,
                                        color: Colors.white70,
                                        letterSpacing: 2.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 8),
                                    // Glow effect for large text (rank or weight)
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Ambient glow behind text
                                        Text(
                                          widget.isRankShare ? widget.userRank.toUpperCase() : kiloStr,
                                          style: AppFonts.barlowCondensed(
                                            fontSize: widget.isRankShare
                                                ? (widget.userRank.length > 8 ? 44.0 : 56.0)
                                                : 72.0,
                                            color: _currentTheme.primaryColor.withValues(alpha: 0.15),
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        // Main text
                                        Text(
                                          widget.isRankShare ? widget.userRank.toUpperCase() : kiloStr,
                                          style: AppFonts.barlowCondensed(
                                            fontSize: widget.isRankShare
                                                ? (widget.userRank.length > 8 ? 42.0 : 54.0)
                                                : 70.0,
                                            color: Colors.white,
                                            letterSpacing: 2,
                                            shadows: [
                                              Shadow(
                                                color: _currentTheme.primaryColor.withValues(alpha: 0.7),
                                                blurRadius: 20,
                                              ),
                                            ],
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                    if (widget.isRankShare && widget.prKilo > 0) ...[
                                      const SizedBox(height: 12),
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
                                // Bottom footer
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
                                      const SizedBox(height: 4),
                                    ],
                                    Text(
                                      'A S T R A L I F T . A P P',
                                      style: AppFonts.nunito(
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                        color: _currentTheme.primaryColor.withValues(alpha: 0.5),
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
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
              const SizedBox(height: 24),

              // --- CUSTOMIZATION PANEL ---
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: const Color(0xFF18181B),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEON PARILTI RENGİ',
                      style: AppFonts.barlowCondensed(
                        fontSize: 14,
                        color: Colors.white70,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Theme circles
                    SizedBox(
                      height: 48,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: StoryTheme.values.length,
                        itemBuilder: (ctx, i) {
                          final t = StoryTheme.values[i];
                          final secili = _currentTheme == t;
                          return GestureDetector(
                            onTap: () => setState(() => _currentTheme = t),
                            child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: secili
                                    ? t.primaryColor.withValues(alpha: 0.15)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: secili ? t.primaryColor : Colors.white.withValues(alpha: 0.15),
                                  width: 1.5,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  t.name.split(' ').last,
                                  style: AppFonts.nunito(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: secili ? t.primaryColor : Colors.white60,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                    const SizedBox(height: 20),
                    // Toggles
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Rütbemi Göster',
                          style: AppFonts.nunito(
                            fontSize: 13,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: _showRank,
                          onChanged: (val) => setState(() => _showRank = val),
                          activeThumbColor: _currentTheme.primaryColor,
                          activeTrackColor: _currentTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Mottoyu Göster',
                          style: AppFonts.nunito(
                            fontSize: 13,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Switch(
                          value: _showLogo,
                          onChanged: (val) => setState(() => _showLogo = val),
                          activeThumbColor: _currentTheme.primaryColor,
                          activeTrackColor: _currentTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // --- SHARE BUTTON ---
              GestureDetector(
                onTap: _isExporting ? null : _shareCard,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: _currentTheme.primaryColor,
                    boxShadow: [
                      BoxShadow(
                        color: _currentTheme.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isExporting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.share_rounded, color: Colors.black, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'HİKAYEDE PAYLAŞ',
                                style: AppFonts.barlowCondensed(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
