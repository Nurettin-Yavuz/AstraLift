import 'dart:convert';

import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/models/exercise_log.dart';
import 'package:astralift/core/models/user_profile.dart';
import 'package:astralift/core/services/auth_service.dart';
import 'package:astralift/core/services/database_service.dart';
import 'package:astralift/core/services/rank_service.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/utils/app_logger.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AnaSayfaTab extends StatefulWidget {
  final UserProfile? profile;
  const AnaSayfaTab({super.key, this.profile});

  @override
  State<AnaSayfaTab> createState() => _AnaSayfaTabState();
}

class _AnaSayfaTabState extends State<AnaSayfaTab> {
  late DateTime _secilenGun;
  final ScrollController _haftaSeritiController = ScrollController();
  final DatabaseService _dbService = DatabaseService();

  String? _activeUid;
  Future<int>? _streakFuture;
  Stream<List<ExerciseLog>>? _dailyLogsStream;

  static const List<String> _gunAdlari = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  static const List<String> _kisaGunAdlari = [
    'Pt',
    'Sa',
    'Ça',
    'Pe',
    'Cu',
    'Ct',
    'Pz',
  ];

  String? get _resolvedUid =>
      widget.profile?.uid ?? AuthService().currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _secilenGun = _bugunBaslangici();
    _syncStreams(force: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bugunaScrollEt());
  }

  @override
  void didUpdateWidget(covariant AnaSayfaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newUid = _resolvedUid;
    if (newUid != _activeUid) {
      _syncStreams(force: true);
    }
  }

  void _syncStreams({bool force = false}) {
    final uid = _resolvedUid;
    if (!force && uid == _activeUid) return;
    _activeUid = uid;
    if (uid != null && uid.isNotEmpty) {
      _streakFuture = _dbService.getStreakCount(uid);
      _dailyLogsStream = _dbService.streamDailyExerciseLogs(uid, _secilenGun);
    } else {
      _streakFuture = null;
      _dailyLogsStream = null;
    }
  }

  void _gunSec(DateTime gun) {
    if (_seciliMi(gun)) return;
    HapticFeedback.selectionClick();
    final uid = _activeUid ?? _resolvedUid;
    setState(() {
      _secilenGun = gun;
      if (uid != null && uid.isNotEmpty) {
        _activeUid = uid;
        _dailyLogsStream = _dbService.streamDailyExerciseLogs(uid, _secilenGun);
      }
    });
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
    if (!mounted || !_haftaSeritiController.hasClients) return;
    const itemGenislik = 66.0;
    final hedef =
        14 * itemGenislik - (MediaQuery.of(context).size.width / 2) + 33;
    _haftaSeritiController.animateTo(
      hedef.clamp(0.0, _haftaSeritiController.position.maxScrollExtent),
      duration: AppDurations.slow,
      curve: AppDurations.enterCurve,
    );
  }

  String get _secilenGunAdi => _gunAdlari[_secilenGun.weekday - 1];

  List<String> get _secilenGunKaslari {
    final profile = widget.profile;
    if (profile == null) return [];
    return profile.antrenmanProgrami[_secilenGunAdi] ?? [];
  }

  String get _selamMesaji {
    final saat = DateTime.now().hour;
    if (saat < 12) return 'GÜNAYDIN';
    if (saat < 18) return 'İYİ GÜNLER';
    return 'İYİ AKŞAMLAR';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final adSoyad =
        widget.profile?.displayName ?? user?.displayName ?? 'Sporcu';
    final rutbe = widget.profile?.currentRank ?? 'Bronze 1';
    final kaslar = _secilenGunKaslari;
    final uid = _activeUid ?? _resolvedUid;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(adSoyad, rutbe),
          _buildHaftaSeridi(),
          Padding(
            padding: AppSpacing.screenHorizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.xl),
                AppSectionHeader(
                  title: _bugunMu(_secilenGun)
                      ? 'BUGÜNÜN ANTRENMANI'
                      : _secilenGunAdi.toUpperCase(),
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildAntrenmaNKarti(kaslar),
                const SizedBox(height: AppSpacing.xl),
                if (uid != null && uid.isNotEmpty) ...[
                  const AppSectionHeader(
                    title: 'GÜNLÜK ANTRENMAN',
                    isUppercase: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildGunlukLoglar(uid),
                  const SizedBox(height: AppSpacing.xl),
                ],
                const AppSectionHeader(
                  title: 'HAFTALIK PROGRAM',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),
                if (widget.profile?.antrenmanProgrami case final program?
                    when program.isNotEmpty)
                  ..._haftalikProgram(
                    program,
                    _secilenGunAdi,
                  )
                else
                  _boslukKart('Program bulunamadı'),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(
                  title: 'PROFİL ÖZETİ',
                  isUppercase: true,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _istatKart(
                        'BOY',
                        '${widget.profile?.boy.toInt() ?? 0} cm',
                        Icons.height_rounded,
                        context.secondaryColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _istatKart(
                        'KİLO',
                        '${widget.profile?.kilo.toInt() ?? 0} kg',
                        Icons.monitor_weight_outlined,
                        context.primaryColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _istatKart(
                        'SPOR',
                        'Hf. ${widget.profile?.sporGunu ?? 0}G',
                        Icons.fitness_center_rounded,
                        context.warningColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: MediaQuery.of(context).padding.bottom + 96,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String adSoyad, String rutbe) {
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
    final currentSeason =
        profile?.currentSeason ?? RankService.getCurrentSeasonId();
    final firstName =
        adSoyad.trim().isNotEmpty ? adSoyad.trim().split(' ').first : 'Sporcu';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        MediaQuery.of(context).padding.top + AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: context.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: context.surfaceBorderColor,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selamMesaji,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.nunito(
                        fontSize: 11,
                        color: context.mutedTextColor,
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      firstName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.barlowCondensed(
                        fontSize: 34,
                        color: context.textColor,
                        letterSpacing: 1.5,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: RankService.getRankGradient(rutbe),
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.cardColor,
                  ),
                  child: ClipOval(
                    child:
                        _buildAvatarImage(profile?.photoUrl, adSoyad, context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            borderColor: renk.withValues(alpha: 0.35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        rutbe.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.barlowCondensed(
                          fontSize: 22,
                          color: renk,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          RankService.getSeasonDisplayName(currentSeason),
                          style: AppFonts.nunito(
                            fontSize: 10,
                            color: context.mutedTextColor,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          RankService.formatVolume(
                            profile?.currentSeasonVolume ?? 0,
                          ),
                          style: AppFonts.barlowCondensed(
                            fontSize: 15,
                            color: context.textColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (nextRank != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: AppRadius.pillBorder,
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: context.surfaceElevatedColor,
                      valueColor: AlwaysStoppedAnimation<Color>(renk),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.mutedTextColor,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          volumeToNext != null
                              ? 'Sıradaki: ${nextRank['name']} (${RankService.formatVolume(volumeToNext)} kaldı)'
                              : 'Sıradaki: ${nextRank['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.mutedTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Efsane seviyeye ulaştın. Işıktan hızlısın.',
                    style: AppFonts.nunito(
                      fontSize: 12,
                      color: renk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Divider(color: context.dividerColor, height: 1),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 12,
                      color: context.mutedTextColor,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'SEZON BİTİŞİ: ',
                      style: AppFonts.nunito(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: context.mutedTextColor,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        RankService.getSeasonEndDateString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (prevSeasonRank.isNotEmpty || _streakFuture != null) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (prevSeasonRank.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.smBorder,
                      color: context.cardColor,
                      border: Border.all(
                        color: context.surfaceBorderColor,
                        width: AppColors.hairlineBorderWidth,
                      ),
                    ),
                    child: Text(
                      'Geçen Sezon: $prevSeasonRank',
                      style: AppFonts.nunito(
                        fontSize: 11,
                        color: context.mutedTextColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (_streakFuture != null)
                  FutureBuilder<int>(
                    future: _streakFuture,
                    builder: (context, snap) {
                      final streak = snap.data ?? 0;
                      if (streak == 0) return const SizedBox.shrink();
                      final streakColor = context.warningColor;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.smBorder,
                          color: streakColor.withValues(alpha: 0.12),
                          border: Border.all(
                            color: streakColor.withValues(alpha: 0.35),
                            width: AppColors.hairlineBorderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              color: streakColor,
                              size: 14,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              '$streak GÜN SERİ',
                              style: AppFonts.barlowCondensed(
                                fontSize: 13,
                                color: streakColor,
                                letterSpacing: 1.2,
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
        ],
      ),
    );
  }

  Widget _buildHaftaSeridi() {
    final gunler = _gorunurGunler;
    final bugun = _bugunBaslangici();

    return Container(
      color: context.scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.lg,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              _formatAyYil(_secilenGun).toUpperCase(),
              style: AppFonts.nunito(
                fontSize: 11,
                color: context.mutedTextColor,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
          SizedBox(
            height: 74,
            child: ListView.builder(
              controller: _haftaSeritiController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              physics: const BouncingScrollPhysics(),
              itemCount: gunler.length,
              itemBuilder: (context, i) {
                final gun = gunler[i];
                final bugunMu = _bugunMu(gun);
                final seciliMi = _seciliMi(gun);
                final gelecekMi = gun.isAfter(bugun);

                return GestureDetector(
                  onTap: gelecekMi ? null : () => _gunSec(gun),
                  child: AnimatedContainer(
                    duration: AppDurations.fast,
                    curve: AppDurations.standardCurve,
                    width: 56,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.lgBorder,
                      color: seciliMi
                          ? context.primaryColor
                          : bugunMu
                              ? context.primaryColor.withValues(alpha: 0.1)
                              : context.cardColor,
                      border: Border.all(
                        color: seciliMi
                            ? context.primaryColor
                            : bugunMu
                                ? context.primaryColor.withValues(alpha: 0.4)
                                : context.surfaceBorderColor,
                        width: AppColors.hairlineBorderWidth,
                      ),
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
                                ? context.onPrimaryColor
                                : gelecekMi
                                    ? context.textColor24
                                    : context.mutedTextColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${gun.day}',
                          style: AppFonts.barlowCondensed(
                            fontSize: 22,
                            color: seciliMi
                                ? context.onPrimaryColor
                                : gelecekMi
                                    ? context.textColor24
                                    : bugunMu
                                        ? context.primaryColor
                                        : context.textColor,
                            height: 1,
                          ),
                        ),
                        if (bugunMu && !seciliMi) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.primaryColor,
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

  Widget _buildAntrenmaNKarti(List<String> kaslar) {
    final gelecek = _secilenGun.isAfter(_bugunBaslangici());
    final statusColor = gelecek ? context.warningColor : context.successColor;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderColor: kaslar.isNotEmpty
          ? context.secondaryColor.withValues(alpha: 0.35)
          : context.surfaceBorderColor,
      child: kaslar.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.smBorder,
                        color: context.secondaryColor.withValues(alpha: 0.12),
                      ),
                      child: Text(
                        _secilenGunAdi.toUpperCase(),
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.secondaryColor,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.smBorder,
                        color: statusColor.withValues(alpha: 0.12),
                      ),
                      child: Text(
                        gelecek ? 'PLANLANDI' : 'ANTRENMAN GÜNÜ',
                        style: AppFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'HEDEF KASLAR',
                  style: AppFonts.nunito(
                    fontSize: 10,
                    color: context.mutedTextColor,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: kaslar.map(_kasChip).toList(),
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.surfaceElevatedColor,
                  ),
                  child: Icon(
                    Icons.hotel_rounded,
                    color: context.mutedTextColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DİNLENME GÜNÜ',
                        style: AppFonts.barlowCondensed(
                          fontSize: 20,
                          color: context.textColor,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kaslar dinlenirken gelişir. Bugünü toparlanmaya ayır.',
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: context.mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildGunlukLoglar(String uid) {
    final stream = _dailyLogsStream;
    if (stream == null) {
      return _boslukKart('Bu gün için henüz egzersiz logu yok.');
    }

    return StreamBuilder<List<ExerciseLog>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const AppLoadingView(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          );
        }

        final error = snapshot.error;
        if (snapshot.hasError && error != null) {
          final failure = AppFailure.fromException(error);
          return AppErrorState(
            title: 'Antrenman verileri alınamadı',
            message: failure.message,
            onRetry: () {
              setState(() {
                _dailyLogsStream =
                    _dbService.streamDailyExerciseLogs(uid, _secilenGun);
              });
            },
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
            Row(
              children: [
                Expanded(
                  child: _gunlukIstatKart(
                    '${loglar.length}',
                    'Egzersiz',
                    Icons.fitness_center_rounded,
                    context.primaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _gunlukIstatKart(
                    '$toplamSet',
                    'Set',
                    Icons.repeat_rounded,
                    context.secondaryColor,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _gunlukIstatKart(
                    '${toplamHacim.toStringAsFixed(0)} kg',
                    'Hacim',
                    Icons.bolt_rounded,
                    context.warningColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...loglar.map(_logKart),
          ],
        );
      },
    );
  }

  Widget _gunlukIstatKart(
    String deger,
    String baslik,
    IconData ikon,
    Color renk,
  ) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
      ),
      borderColor: renk.withValues(alpha: 0.25),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 18),
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            deger,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.barlowCondensed(
              fontSize: 20,
              color: context.textColor,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            baslik.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.nunito(
              fontSize: 9,
              color: context.mutedTextColor,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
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

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  log.hareketAdi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.smBorder,
                  color: context.primaryColor.withValues(alpha: 0.12),
                ),
                child: Text(
                  '${log.setler.length} set · ${toplamHacim.toStringAsFixed(0)} kg',
                  style: AppFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          if (log.setler.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: log.setler.map((set) {
                final kiloStr = set.kilo == set.kilo.toInt()
                    ? '${set.kilo.toInt()}'
                    : '${set.kilo}';
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.smBorder,
                    color: context.surfaceElevatedColor,
                    border: Border.all(
                      color: context.surfaceBorderColor,
                      width: AppColors.hairlineBorderWidth,
                    ),
                  ),
                  child: Text(
                    'S${set.setNo}: ${kiloStr}kg x ${set.tekrar}',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      color: context.textColor70,
                      fontWeight: FontWeight.w600,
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

  Widget _kasChip(String kas) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: AppRadius.pillBorder,
        color: context.secondaryColor.withValues(alpha: 0.12),
        border: Border.all(
          color: context.secondaryColor.withValues(alpha: 0.35),
          width: AppColors.hairlineBorderWidth,
        ),
      ),
      child: Text(
        kas,
        style: AppFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: context.secondaryColor,
        ),
      ),
    );
  }

  List<Widget> _haftalikProgram(
    Map<String, List<String>> program,
    String secilenGun,
  ) {
    const gunSirasi = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    return gunSirasi.map((gun) {
      final kaslar = program[gun] ?? [];
      final buBugun = gun == secilenGun;
      return AppCard(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        backgroundColor: buBugun
            ? context.secondaryColor.withValues(alpha: 0.08)
            : context.cardColor,
        borderColor: buBugun
            ? context.secondaryColor.withValues(alpha: 0.4)
            : context.surfaceBorderColor,
        child: Row(
          children: [
            if (buBugun)
              Container(
                width: 3,
                height: 24,
                margin: const EdgeInsets.only(right: AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.pillBorder,
                  color: context.secondaryColor,
                ),
              ),
            SizedBox(
              width: 92,
              child: Text(
                gun.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.barlowCondensed(
                  fontSize: 16,
                  color: buBugun ? context.secondaryColor : context.textColor,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: kaslar.isEmpty
                  ? Text(
                      'Dinlenme',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color: context.mutedTextColor,
                        fontStyle: FontStyle.italic,
                      ),
                    )
                  : Text(
                      kaslar.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.nunito(
                        fontSize: 12,
                        color:
                            buBugun ? context.textColor : context.mutedTextColor,
                        fontWeight:
                            buBugun ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _istatKart(
    String baslik,
    String deger,
    IconData ikon,
    Color renk,
  ) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.sm,
      ),
      borderColor: renk.withValues(alpha: 0.25),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 20),
          const SizedBox(height: AppSpacing.sm),
          Text(
            deger,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.barlowCondensed(
              fontSize: 18,
              color: context.textColor,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            baslik,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.nunito(
              fontSize: 9,
              color: context.mutedTextColor,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _boslukKart(String mesaj) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xl,
        horizontal: AppSpacing.lg,
      ),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(
              Icons.inbox_outlined,
              color: context.mutedTextColor,
              size: 28,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              mesaj,
              style: AppFonts.nunito(
                fontSize: 13,
                color: context.mutedTextColor,
              ),
              textAlign: TextAlign.center,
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
          AppLogger.warn('AnaSayfaTab', 'Avatar base64 decode hatası', e);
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
          fontSize: 22,
          color: context.textColor,
        ),
      ),
    );
  }

  String _formatAyYil(DateTime gun) {
    const aylar = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return '${aylar[gun.month - 1]} ${gun.year}';
  }
}
