import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/models/exercise_log.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_logger.dart';
import '../../ai/ai_coach_screen.dart';

class AnaSayfaTab extends StatefulWidget {
  final UserProfile? profile;
  const AnaSayfaTab({super.key, this.profile});

  @override
  State<AnaSayfaTab> createState() => _AnaSayfaTabState();
}

class _AnaSayfaTabState extends State<AnaSayfaTab> {
  late DateTime _secilenGun;
  final ScrollController _haftaSeritiController = ScrollController();

  static const List<String> _gunAdlari = [
    'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
    'Cuma', 'Cumartesi', 'Pazar'
  ];
  static const List<String> _kisaGunAdlari = [
    'Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'
  ];

  @override
  void initState() {
    super.initState();
    _secilenGun = _bugunBaslangici();
    // Bugünün butonuna scroll et
    WidgetsBinding.instance.addPostFrameCallback((_) => _bugunaScrollEt());
  }

  @override
  void dispose() {
    _haftaSeritiController.dispose();
    super.dispose();
  }

  DateTime _bugunBaslangici() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool _bugunMu(DateTime gun) {
    final bugun = _bugunBaslangici();
    return gun.year == bugun.year &&
        gun.month == bugun.month &&
        gun.day == bugun.day;
  }

  bool _seciliMi(DateTime gun) {
    return gun.year == _secilenGun.year &&
        gun.month == _secilenGun.month &&
        gun.day == _secilenGun.day;
  }

  /// Bugünden geriye ve ileriye 14 gün (toplam 29 günlük pencere)
  List<DateTime> get _gorunurGunler {
    final bugun = _bugunBaslangici();
    return List.generate(29, (i) => bugun.subtract(Duration(days: 14 - i)));
  }

  void _bugunaScrollEt() {
    // 14 = bugünün indeksi; her item ~70 genişliğinde
    const itemGenislik = 70.0;
    final hedef = 14 * itemGenislik - (MediaQuery.of(context).size.width / 2) + 35;
    _haftaSeritiController.animateTo(
      hedef.clamp(0.0, double.infinity),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  String get _secilenGunAdi {
    return _gunAdlari[_secilenGun.weekday - 1];
  }

  List<String> get _secilenGunKaslari {
    if (widget.profile == null) return [];
    return widget.profile!.antrenmanProgrami[_secilenGunAdi] ?? [];
  }



  String get _selamMesaji {
    final saat = DateTime.now().hour;
    if (saat < 12) return 'GÜNAYDIN,';
    if (saat < 18) return 'İYİ GÜNLER,';
    return 'İYİ AKŞAMLAR,';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final adSoyad =
        widget.profile?.displayName ?? user?.displayName ?? 'Sporcu';
    final rutbe = widget.profile?.currentRank ?? 'Bronze 1';
    final kaslar = _secilenGunKaslari;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER ──
          _buildHeader(adSoyad, rutbe),

          // ── HAFTALIK GÜN ŞERİDİ ──
          _buildHaftaSeridi(),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),

                // ── SEÇİLEN GÜNÜN ANTRENMAN KARTI ──
                _sectionBaslik(
                  _bugunMu(_secilenGun) ? 'BUGÜN' : _secilenGunAdi.toUpperCase(),
                  Icons.fitness_center_rounded,
                  const Color(0xFF42A5F5),
                ),
                const SizedBox(height: 12),
                _buildAntrenmaNKarti(kaslar),

                const SizedBox(height: 24),

                // ── GÜNLÜK EGZERSİZ LOGLARI ──
                if (user != null) ...[
                  _sectionBaslik(
                    'GÜNLÜK ANTRENMAN',
                    Icons.bar_chart_rounded,
                    const Color(0xFFAB47BC),
                  ),
                  const SizedBox(height: 12),
                  _buildGunlukLoglar(user.uid),
                ],

                const SizedBox(height: 24),

                // ── HAFTALIK PROGRAM ──
                _sectionBaslik(
                  'HAFTALIK PROGRAM',
                  Icons.calendar_month_rounded,
                  const Color(0xFFFFD600),
                ),
                const SizedBox(height: 12),

                if (widget.profile?.antrenmanProgrami != null &&
                    widget.profile!.antrenmanProgrami.isNotEmpty)
                  ..._haftalikProgram(
                    widget.profile!.antrenmanProgrami,
                    _secilenGunAdi,
                  )
                else
                  _boslukKart('Program bulunamadı'),

                const SizedBox(height: 24),

                // ── PROFİL ÖZETİ ──
                _sectionBaslik(
                  'PROFİL ÖZETİ',
                  Icons.person_outline_rounded,
                  const Color(0xFF42A5F5),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _istatKart(
                        'BOY',
                        '${widget.profile?.boy.toInt() ?? 0} cm',
                        Icons.height_rounded,
                        const Color(0xFF42A5F5),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _istatKart(
                        'KİLO',
                        '${widget.profile?.kilo.toInt() ?? 0} kg',
                        Icons.monitor_weight_outlined,
                        const Color(0xFFAB47BC),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _istatKart(
                        'SPOR',
                        'Hf. ${widget.profile?.sporGunu ?? 0}G',
                        Icons.fitness_center_rounded,
                        const Color(0xFFFFD600),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: MediaQuery.of(context).padding.bottom + 90),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────────────
  Widget _buildHeader(String adSoyad, String rutbe) {
    final user = AuthService().currentUser;
    final profile = widget.profile;
    final renk = RankService.getRankColor(rutbe);
    final nextRank = RankService.getNextRank(rutbe);
    final progress = RankService.progressToNextRank(
      rutbe,
      profile?.currentSeasonVolume ?? 0,
    );
    final volumeToNext = RankService.volumeToNextRank(
      rutbe,
      profile?.currentSeasonVolume ?? 0,
    );
    final prevSeasonRank = profile?.previousSeasonRank ?? '';
    final currentSeason = profile?.currentSeason ?? RankService.getCurrentSeasonId();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 20,
        24,
        20,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.scaffoldBackgroundColor,
            renk.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Ad + Avatar ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selamMesaji,
                    style: AppFonts.nunito(
                      fontSize: 12,
                      color: context.textColor38,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        adSoyad.split(' ').first.toUpperCase(),
                        style: AppFonts.barlowCondensed(
                          fontSize: 36,
                          color: context.textColor,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.menu_book_rounded,
                          color: Color(0xFFAB47BC),
                          size: 24,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SporcuRehberiEkrani(),
                            ),
                          );
                        },
                        tooltip: 'Sporcu Rehberi',
                      ),
                    ],
                  ),
                ],
              ),
              // Avatar
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: RankService.getRankGradient(rutbe),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: renk.withValues(alpha: 0.35),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.scaffoldBackgroundColor,
                  ),
                  child: ClipOval(
                    child: _buildAvatarImage(profile?.photoUrl, adSoyad, context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Rütbe Kartı ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: renk.withValues(alpha: 0.07),
              border: Border.all(color: renk.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Rütbe
                    Row(
                      children: [
                        Text(
                          rutbe.toUpperCase(),
                          style: AppFonts.barlowCondensed(
                            fontSize: 20,
                            color: renk,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                    // Sezon + hacim
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          RankService.getSeasonDisplayName(currentSeason),
                          style: AppFonts.nunito(
                            fontSize: 10,
                            color: context.textColor38,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          RankService.formatVolume(profile?.currentSeasonVolume ?? 0),
                          style: AppFonts.barlowCondensed(
                            fontSize: 14,
                            color: context.textColor54,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (nextRank != null) ...[
                  const SizedBox(height: 10),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: context.textColor.withValues(alpha: 0.06),
                      valueColor: AlwaysStoppedAnimation<Color>(renk),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${(progress * 100).toInt()}% tamamlandı',
                        style: AppFonts.nunito(
                          fontSize: 10,
                          color: context.textColor38,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            'Sıradaki: ',
                            style: AppFonts.nunito(
                              fontSize: 10,
                              color: context.textColor24,
                            ),
                          ),
                          Text(
                            nextRank['name'] as String,
                            style: AppFonts.nunito(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: renk.withValues(alpha: 0.8),
                            ),
                          ),
                          if (volumeToNext != null)
                            Text(
                              '  (${RankService.formatVolume(volumeToNext)} kaldı)',
                              style: AppFonts.nunito(
                                fontSize: 10,
                                color: context.textColor24,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    'Efsane seviyeye ulaştın. Işıktan hızlısın!',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      color: renk.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Divider(color: renk.withValues(alpha: 0.15), height: 1),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 11, color: renk.withValues(alpha: 0.6)),
                    const SizedBox(width: 6),
                    Text(
                      'SEZON BİTİŞİ: ',
                      style: AppFonts.nunito(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: renk.withValues(alpha: 0.6),
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      RankService.getSeasonEndDateString(),
                      style: AppFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: context.textColor54,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Badge satırı: Geçen Sezon + Streak ──
          const SizedBox(height: 10),
          Row(
            children: [
              // Geçen sezon badge'i
              if (prevSeasonRank.isNotEmpty) ...[              
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: context.textColor.withValues(alpha: 0.04),
                    border: Border.all(
                      color: context.textColor.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Geçen Sezon: $prevSeasonRank',
                        style: AppFonts.nunito(
                          fontSize: 11,
                          color: context.textColor38,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // Streak badge
              if (user != null)
                FutureBuilder<int>(
                  future: DatabaseService().getStreakCount(user.uid),
                  builder: (context, snap) {
                    final streak = snap.data ?? 0;
                    if (streak == 0) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: const Color(0xFFFF6D00).withValues(alpha: 0.12),
                        border: Border.all(
                          color: const Color(0xFFFF6D00).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.whatshot_rounded, color: Color(0xFFFF6D00), size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '$streak GÜN',
                            style: AppFonts.barlowCondensed(
                              fontSize: 14,
                              color: const Color(0xFFFF6D00),
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }


  // ─────────────────────────────────────────────────────────────
  // HAFTALIK GÜN ŞERİDİ
  // ─────────────────────────────────────────────────────────────
  Widget _buildHaftaSeridi() {
    final gunler = _gorunurGunler;
    final bugun = _bugunBaslangici();

    return Container(
      color: context.scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 10),
            child: Text(
              _formatAyYil(_secilenGun),
              style: AppFonts.nunito(
                fontSize: 12,
                color: context.textColor38,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ),
          SizedBox(
            height: 76,
            child: ListView.builder(
              controller: _haftaSeritiController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              physics: const BouncingScrollPhysics(),
              itemCount: gunler.length,
              itemBuilder: (context, i) {
                final gun = gunler[i];
                final bugunMu = _bugunMu(gun);
                final seciliMi = _seciliMi(gun);
                final gelecekMi = gun.isAfter(bugun);

                return GestureDetector(
                  onTap: () {
                    if (!gelecekMi) {
                      setState(() => _secilenGun = gun);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 56,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: seciliMi
                          ? context.secondaryColor
                          : bugunMu
                              ? context.secondaryColor.withValues(alpha: 0.15)
                              : context.textColor.withValues(alpha: 0.04),
                      border: Border.all(
                        color: seciliMi
                            ? context.secondaryColor
                            : bugunMu
                                ? context.secondaryColor.withValues(alpha: 0.4)
                                : Colors.transparent,
                        width: 1.5,
                      ),
                      boxShadow: seciliMi
                          ? [
                              BoxShadow(
                                color: context.secondaryColor.withValues(alpha: 0.4),
                                blurRadius: 12,
                                spreadRadius: 0,
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _kisaGunAdlari[gun.weekday - 1],
                          style: AppFonts.nunito(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: seciliMi
                                ? Colors.white
                                : gelecekMi
                                    ? context.textColor24
                                    : context.textColor38,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${gun.day}',
                          style: AppFonts.barlowCondensed(
                            fontSize: 22,
                            color: seciliMi
                                ? Colors.white
                                : gelecekMi
                                    ? context.textColor24
                                    : bugunMu
                                        ? context.secondaryColor
                                        : context.textColor54,
                            height: 1,
                          ),
                        ),
                        if (bugunMu && !seciliMi) ...[
                          const SizedBox(height: 4),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.secondaryColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ANTRENMAN KARTI (seçilen günün kas grupları)
  // ─────────────────────────────────────────────────────────────
  Widget _buildAntrenmaNKarti(List<String> kaslar) {
    final gelecek = _secilenGun.isAfter(_bugunBaslangici());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.isDarkMode
              ? (kaslar.isNotEmpty
                  ? [const Color(0xFF1A1A35), const Color(0xFF111128)]
                  : [const Color(0xFF1A1A1A), const Color(0xFF111111)])
              : (kaslar.isNotEmpty
                  ? [const Color(0xFFEBF5FE), const Color(0xFFD6EBFD)]
                  : [const Color(0xFFF1F3F5), const Color(0xFFE9ECEF)]),
        ),
        border: Border.all(
          color: kaslar.isNotEmpty
              ? const Color(0xFF42A5F5).withValues(alpha: 0.3)
              : context.textColor10,
        ),
        boxShadow: [
          BoxShadow(
            color: kaslar.isNotEmpty
                ? const Color(0xFF42A5F5).withValues(alpha: 0.08)
                : Colors.transparent,
            blurRadius: 20,
          ),
        ],
      ),
      child: kaslar.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: const Color(0xFF42A5F5).withValues(alpha: 0.15),
                      ),
                      child: Text(
                        _secilenGunAdi.toUpperCase(),
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF42A5F5),
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: gelecek
                            ? Colors.orange.withValues(alpha: 0.12)
                            : Colors.green.withValues(alpha: 0.15),
                      ),
                      child: Text(
                        gelecek ? 'PLANLANDI' : 'ANTRENMAN GÜNÜ',
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: gelecek ? Colors.orange : Colors.green,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'HEDEF KASLAR',
                  style: AppFonts.nunito(
                    fontSize: 10,
                    color: context.textColor30,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kaslar.map((kas) => _kasChip(kas)).toList(),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.textColor.withValues(alpha: 0.05),
                  ),
                  child: Icon(
                    Icons.hotel_rounded,
                    color: context.textColor30,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DİNLENME GÜNÜ',
                      style: AppFonts.barlowCondensed(
                        fontSize: 20,
                        color: context.textColor54,
                        letterSpacing: 1.5,
                      ),
                    ),
                    Text(
                      'Kaslar uyurken büyür. İyi dinlen!',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color: context.textColor30,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // GÜNLÜK EGZERSİZ LOGLARI (Firestore stream)
  // ─────────────────────────────────────────────────────────────
  Widget _buildGunlukLoglar(String uid) {
    return StreamBuilder<List<ExerciseLog>>(
      stream: DatabaseService().streamDailyExerciseLogs(uid, _secilenGun),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: CircularProgressIndicator(
                color: Color(0xFFAB47BC),
                strokeWidth: 2,
              ),
            ),
          );
        }

        final loglar = snapshot.data ?? [];

        if (loglar.isEmpty) {
          return _boslukKart(
            _secilenGun.isAfter(_bugunBaslangici())
                ? 'Bu gün henüz gelmedi.'
                : 'Bu gün için henüz egzersiz logu yok.',
          );
        }

        // İstatistikler
        int toplamSet = 0;
        double toplamHacim = 0;
        for (final log in loglar) {
          toplamSet += log.setler.length;
          for (final set in log.setler) {
            toplamHacim += set.kilo * set.tekrar;
          }
        }

        return Column(
          children: [
            // İstatistik kartları
            Row(
              children: [
                Expanded(
                  child: _gunlukIstatKart(
                    '${loglar.length}',
                    'Egzersiz',
                    Icons.fitness_center_rounded,
                    const Color(0xFFAB47BC),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _gunlukIstatKart(
                    '$toplamSet',
                    'Set',
                    Icons.repeat_rounded,
                    const Color(0xFF42A5F5),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _gunlukIstatKart(
                    '${toplamHacim.toStringAsFixed(0)} kg',
                    'Hacim',
                    Icons.bolt_rounded,
                    const Color(0xFFFFD600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Egzersiz listesi
            ...loglar.map((log) => _logKart(log)),
          ],
        );
      },
    );
  }

  Widget _gunlukIstatKart(
      String deger, String baslik, IconData ikon, Color renk) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: renk.withValues(alpha: 0.08),
        border: Border.all(color: renk.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 18),
          const SizedBox(height: 6),
          Text(
            deger,
            style: AppFonts.barlowCondensed(
              fontSize: 20,
              color: context.textColor,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            baslik,
            style: AppFonts.nunito(
              fontSize: 9,
              color: context.textColor30,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _logKart(ExerciseLog log) {
    final toplamHacim = log.setler.fold<double>(
      0,
      (sum, s) => sum + s.kilo * s.tekrar,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: context.isDarkMode ? const Color(0xFF111120) : context.cardColor,
        border: Border.all(color: const Color(0xFFAB47BC).withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  log.hareketAdi,
                  style: AppFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFFAB47BC).withValues(alpha: 0.15),
                ),
                child: Text(
                  '${log.setler.length} set • ${toplamHacim.toStringAsFixed(0)} kg',
                  style: AppFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFAB47BC),
                  ),
                ),
              ),
            ],
          ),
          if (log.setler.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: log.setler.map((set) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: context.textColor.withValues(alpha: 0.05),
                    border: Border.all(
                      color: context.textColor.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    'S${set.setNo}: ${set.kilo}kg × ${set.tekrar}',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      color: context.textColor54,
                      fontWeight: FontWeight.w500,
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

  // ─────────────────────────────────────────────────────────────
  // YARDIMCI WİDGETLER
  // ─────────────────────────────────────────────────────────────

  Widget _sectionBaslik(String baslik, IconData ikon, Color renk) {
    return Row(
      children: [
        Icon(ikon, color: renk, size: 16),
        const SizedBox(width: 8),
        Text(
          baslik,
          style: AppFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: renk,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _kasChip(String kas) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF42A5F5).withValues(alpha: 0.12),
        border: Border.all(
          color: const Color(0xFF42A5F5).withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        kas,
        style: AppFonts.nunito(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF42A5F5),
        ),
      ),
    );
  }

  List<Widget> _haftalikProgram(
      Map<String, List<String>> program, String secilenGun) {
    const gunSirasi = [
      'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe',
      'Cuma', 'Cumartesi', 'Pazar'
    ];
    return gunSirasi.map((gun) {
      final kaslar = program[gun] ?? [];
      final buBugun = gun == secilenGun;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: buBugun
              ? const Color(0xFF42A5F5).withValues(alpha: 0.1)
              : context.cardColor,
          border: Border.all(
            color: buBugun
                ? const Color(0xFF42A5F5).withValues(alpha: 0.4)
                : context.textColor.withValues(alpha: 0.05),
            width: buBugun ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            if (buBugun)
              Container(
                width: 4,
                height: 32,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: const Color(0xFF42A5F5),
                ),
              ),
            SizedBox(
              width: 90,
              child: Text(
                gun.toUpperCase(),
                style: AppFonts.barlowCondensed(
                  fontSize: 16,
                  color: buBugun ? const Color(0xFF42A5F5) : context.textColor54,
                  letterSpacing: 1,
                ),
              ),
            ),
            Expanded(
              child: kaslar.isEmpty
                  ? Text(
                      'Dinlenme',
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color: context.textColor24,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  : Text(
                      kaslar.join(' • '),
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color: buBugun ? context.textColor70 : context.textColor38,
                        fontWeight: buBugun
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _istatKart(
      String baslik, String deger, IconData ikon, Color renk) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: context.cardColor,
        border: Border.all(color: renk.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 20),
          const SizedBox(height: 8),
          Text(
            deger,
            style: AppFonts.barlowCondensed(
              fontSize: 18,
              color: context.textColor,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            baslik,
            style: AppFonts.nunito(
              fontSize: 9,
              color: context.textColor30,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _boslukKart(String mesaj) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: context.cardColor,
        border: Border.all(color: context.textColor10),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            color: context.textColor24,
            size: 32,
          ),
          const SizedBox(height: 10),
          Text(
            mesaj,
            style: AppFonts.nunito(fontSize: 13, color: context.textColor30),
            textAlign: TextAlign.center,
          ),
        ],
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
          AppLogger.warn('AnaSayfaTab', 'Avatar base64 decode hatası', e);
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
          fontSize: 22,
          color: context.textColor,
        ),
      ),
    );
  }

  String _formatAyYil(DateTime gun) {
    const aylar = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
    ];
    return '${aylar[gun.month - 1]} ${gun.year}';
  }
}
