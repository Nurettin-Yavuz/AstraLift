import 'dart:convert';
import 'dart:ui';

import 'package:astralift/core/constants/exercise_library.dart';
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

import '../../premium/premium_paywall_screen.dart';
import '../../profile/geri_bildirim_ekrani.dart';
import '../../profile/profil_ayarlari_ekrani.dart';
import '../widgets/pr_story_generator_screen.dart';

class ProfilTab extends StatefulWidget {
  final UserProfile? profile;
  const ProfilTab({super.key, this.profile});

  @override
  State<ProfilTab> createState() => _ProfilTabState();
}

class _ProfilTabState extends State<ProfilTab> {
  final DatabaseService _dbService = DatabaseService();

  String? _activeUid;
  Stream<List<Map<String, dynamic>>>? _kiloGecmisiStream;
  Stream<List<ExerciseLog>>? _allLogsStream;

  String? get _resolvedUid =>
      widget.profile?.uid ?? AuthService().currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _syncStreams(force: true);
  }

  @override
  void didUpdateWidget(covariant ProfilTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_resolvedUid != _activeUid) {
      _syncStreams(force: true);
    }
  }

  void _syncStreams({bool force = false}) {
    final uid = _resolvedUid;
    if (!force && uid == _activeUid) return;
    _activeUid = uid;
    if (uid != null && uid.isNotEmpty) {
      _kiloGecmisiStream = _dbService.streamKiloGecmisi(uid);
      _allLogsStream = _dbService.streamAllExerciseLogs(uid);
    } else {
      _kiloGecmisiStream = null;
      _allLogsStream = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final profile = widget.profile;
    final uid = _activeUid ?? _resolvedUid;
    final adSoyad = profile?.displayName ?? user?.displayName ?? 'Sporcu';
    final eposta = profile?.email ?? user?.email ?? '';

    final rutbe = profile?.currentRank ?? 'Bronze 1';
    final renk = RankService.getRankColor(rutbe);
    final currentVolume = profile?.currentSeasonVolume ?? 0.0;
    final progress = RankService.progressToNextRank(rutbe, currentVolume);
    final nextRank = RankService.getNextRank(rutbe);
    final volumeToNext = RankService.volumeToNextRank(rutbe, currentVolume);
    final currentSeason =
        profile?.currentSeason ?? RankService.getCurrentSeasonId();
    final premiumColor = context.warningColor;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              MediaQuery.of(context).padding.top + AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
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
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: context.textColor70,
                        ),
                        tooltip: 'Dilek & Şikayet Kutusu',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const GeriBildirimEkrani(),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.settings_outlined,
                          color: context.textColor70,
                        ),
                        tooltip: 'Profil Ayarları',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  ProfilAyarlariEkrani(profile: profile),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [context.secondaryColor, context.primaryColor],
                    ),
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.cardColor,
                    ),
                    child: ClipOval(
                      child: _buildAvatarImage(
                        profile?.photoUrl,
                        adSoyad,
                        context,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  adSoyad.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppFonts.barlowCondensed(
                    fontSize: 28,
                    color: context.textColor,
                    letterSpacing: 1.8,
                  ),
                ),
                if (eposta.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    eposta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.nunito(
                      fontSize: 13,
                      color: context.mutedTextColor,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (profile?.isPremium == true)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: premiumColor.withValues(alpha: 0.14),
                      borderRadius: AppRadius.mdBorder,
                      border: Border.all(
                        color: premiumColor.withValues(alpha: 0.55),
                        width: AppColors.hairlineBorderWidth,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.workspace_premium_rounded,
                          color: premiumColor,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'PRO ÜYE',
                          style: AppFonts.barlowCondensed(
                            color: premiumColor,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (uid != null && uid.isNotEmpty)
                  AppButton(
                    label: "PRO'ya Yükselt",
                    icon: Icons.workspace_premium_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PremiumPaywallScreen(uid: uid),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.mdBorder,
                        color: renk.withValues(alpha: 0.12),
                        border: Border.all(
                          color: renk.withValues(alpha: 0.4),
                          width: AppColors.hairlineBorderWidth,
                        ),
                      ),
                      child: Text(
                        rutbe.toUpperCase(),
                        style: AppFonts.barlowCondensed(
                          fontSize: 20,
                          color: renk,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                    if (profile?.previousSeasonRank case final prevRank?
                        when prevRank.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.mdBorder,
                          color: context.cardColor,
                          border: Border.all(
                            color: context.surfaceBorderColor,
                            width: AppColors.hairlineBorderWidth,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'GEÇEN SEZON',
                              style: AppFonts.nunito(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: context.mutedTextColor,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              prevRank.toUpperCase(),
                              style: AppFonts.barlowCondensed(
                                fontSize: 13,
                                color: RankService.getRankColor(
                                  prevRank,
                                ),
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.screenHorizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nextRank != null
                                  ? 'SONRAKİ HEDEF: ${(nextRank['name'] as String).toUpperCase()}'
                                  : 'ASTRA SEVİYESİNE ULAŞILDI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: context.mutedTextColor,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            nextRank != null
                                ? '${RankService.formatVolume(volumeToNext ?? 0)} kaldı'
                                : 'MAKSİMUM',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              color: renk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ClipRRect(
                        borderRadius: AppRadius.pillBorder,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: context.surfaceElevatedColor,
                          valueColor: AlwaysStoppedAnimation<Color>(renk),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${RankService.formatVolume(currentVolume)} / ${nextRank != null ? RankService.formatVolume((nextRank['minVolume'] as int).toDouble()) : 'Sınırsız'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.nunito(
                                fontSize: 12,
                                color: context.textColor70,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            RankService.getSeasonDisplayName(currentSeason),
                            style: AppFonts.nunito(
                              fontSize: 12,
                              color: context.mutedTextColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(color: context.dividerColor, height: 1),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 12,
                                color: context.mutedTextColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'SEZON BİTİŞİ',
                                style: AppFonts.nunito(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: context.mutedTextColor,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            RankService.getSeasonEndDateString(),
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.textColor,
                            ),
                          ),
                        ],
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
                Row(
                  children: [
                    Expanded(
                      child: _profilBilgiKarti(
                        context,
                        'BOY',
                        '${profile?.boy.toInt() ?? 0} cm',
                        Icons.height_rounded,
                        context.secondaryColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _profilBilgiKarti(
                        context,
                        'KİLO',
                        '${profile?.kilo.toInt() ?? 0} kg',
                        Icons.monitor_weight_outlined,
                        context.primaryColor,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _profilBilgiKarti(
                        context,
                        'SPOR GÜNÜ',
                        'Hf. ${profile?.sporGunu ?? 0}',
                        Icons.fitness_center_rounded,
                        context.warningColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                if (uid != null && uid.isNotEmpty) ...[
                  const AppSectionHeader(
                    title: 'KİLO TAKİP GEÇMİŞİ',
                    isUppercase: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _buildKiloGecmisiSection(context, uid, profile),
                  const SizedBox(height: AppSpacing.xl),
                  _buildPrRecordsList(
                    context,
                    uid,
                    adSoyad,
                    rutbe,
                    profile?.photoUrl,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],
                SizedBox(height: MediaQuery.of(context).padding.bottom + 96),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKiloGecmisiSection(
    BuildContext context,
    String uid,
    UserProfile? profile,
  ) {
    final stream = _kiloGecmisiStream;
    if (stream == null) return const SizedBox.shrink();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const AppLoadingView(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
          );
        }

        final error = snapshot.error;
        if (snapshot.hasError && error != null) {
          final failure = AppFailure.fromException(error);
          return AppErrorState(
            title: 'Kilo geçmişi yüklenemedi',
            message: failure.message,
            onRetry: () => setState(() => _syncStreams(force: true)),
          );
        }

        List<Map<String, dynamic>> gecmis = snapshot.data ?? [];

        if (gecmis.isEmpty && profile != null && profile.kilo > 0) {
          gecmis = [
            {
              'kilo': profile.kilo,
              'tarih': profile.joinedAt ?? DateTime.now(),
            },
          ];
        }

        if (gecmis.isEmpty) {
          return AppCard(
            child: Center(
              child: Text(
                'Henüz kilo geçmişi kaydı bulunmuyor.',
                style: AppFonts.nunito(
                  color: context.mutedTextColor,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }

        final isPremium = profile?.isPremium ?? false;
        if (!isPremium) {
          final premiumColor = context.warningColor;
          return Stack(
            alignment: Alignment.center,
            children: [
              ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
                child: Opacity(
                  opacity: 0.35,
                  child: IgnorePointer(
                    child: KiloGrafigi(gecmis: gecmis),
                  ),
                ),
              ),
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PremiumPaywallScreen(uid: uid),
                        ),
                      );
                    },
                    borderRadius: AppRadius.lgBorder,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              color: premiumColor,
                              size: 30,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'PRO ÜYELERE ÖZEL: KİLO ANALİZİ',
                              textAlign: TextAlign.center,
                              style: AppFonts.barlowCondensed(
                                color: premiumColor,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Grafiği açmak için dokunun',
                              style: AppFonts.nunito(
                                color: context.mutedTextColor,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return KiloGrafigi(gecmis: gecmis);
      },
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
          AppLogger.warn('ProfilTab', 'Avatar base64 decode hatası', e);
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
          fontSize: 40,
          color: context.textColor,
        ),
      ),
    );
  }

  Widget _profilBilgiKarti(
    BuildContext context,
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
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPrRecordsList(
    BuildContext context,
    String uid,
    String adSoyad,
    String rutbe,
    String? photoUrl,
  ) {
    final stream = _allLogsStream;
    if (stream == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'KİŞİSEL REKORLAR (PR)',
          isUppercase: true,
        ),
        const SizedBox(height: AppSpacing.md),
        StreamBuilder<List<ExerciseLog>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const AppLoadingView(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              );
            }

            final error = snapshot.error;
            if (snapshot.hasError && error != null) {
              final failure = AppFailure.fromException(error);
              return AppErrorState(
                title: 'Kişisel rekorlar yüklenemedi',
                message: failure.message,
                onRetry: () => setState(() => _syncStreams(force: true)),
              );
            }

            final logs = snapshot.data ?? [];
            if (logs.isEmpty) {
              return AppCard(
                child: Center(
                  child: Text(
                    'Henüz egzersiz kaydı bulunmuyor.',
                    style: AppFonts.nunito(
                      color: context.mutedTextColor,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }

            final Map<String, double> prMap = {};
            for (final log in logs) {
              for (final set in log.setler) {
                final currentPr = prMap[log.hareketAdi] ?? 0.0;
                if (set.kilo > currentPr) {
                  prMap[log.hareketAdi] = set.kilo;
                }
              }
            }

            if (prMap.isEmpty) {
              return AppCard(
                child: Center(
                  child: Text(
                    'Henüz egzersiz kaydı bulunmuyor.',
                    style: AppFonts.nunito(
                      color: context.mutedTextColor,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }

            final List<Map<String, dynamic>> prList = prMap.entries.map((entry) {
              final String exerciseName = entry.key;
              final double weight = entry.value;
              final String kasGrubu =
                  ExerciseLibrary.getMuscleGroupForExercise(exerciseName);
              return {
                'exercise': exerciseName,
                'weight': weight,
                'kasGrubu': kasGrubu,
              };
            }).toList();

            const List<String> muscleOrder = [
              'Göğüs',
              'Sırt',
              'Bacak',
              'Omuz',
              'Biceps',
              'Triceps',
              'Karın',
              'Kardiyo',
              'Kalistenik',
              'Diğer',
            ];

            prList.sort((a, b) {
              final aKas = a['kasGrubu'] as String;
              final bKas = b['kasGrubu'] as String;

              int aIdx = muscleOrder.indexOf(aKas);
              if (aIdx == -1) aIdx = muscleOrder.length - 1;
              int bIdx = muscleOrder.indexOf(bKas);
              if (bIdx == -1) bIdx = muscleOrder.length - 1;

              if (aIdx != bIdx) {
                return aIdx.compareTo(bIdx);
              }
              return (a['exercise'] as String)
                  .compareTo(b['exercise'] as String);
            });

            return AppCard(
              padding: EdgeInsets.zero,
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: prList.length,
                separatorBuilder: (context, index) => Divider(
                  color: context.dividerColor,
                  height: 1,
                  indent: AppSpacing.lg,
                  endIndent: AppSpacing.lg,
                ),
                itemBuilder: (context, index) {
                  final item = prList[index];
                  final String ex = item['exercise'] as String;
                  final double weight = item['weight'] as double;
                  final String kasGrubu = item['kasGrubu'] as String;
                  final Color renk = _getKasGrubuColor(kasGrubu);
                  final IconData ikon = _getKasGrubuIcon(kasGrubu);

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: renk.withValues(alpha: 0.12),
                            border: Border.all(
                              color: renk.withValues(alpha: 0.3),
                              width: AppColors.hairlineBorderWidth,
                            ),
                          ),
                          child: Icon(ikon, color: renk, size: 18),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex,
                                style: AppFonts.nunito(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.textColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                kasGrubu.toUpperCase(),
                                style: AppFonts.nunito(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: context.mutedTextColor,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${weight.toStringAsFixed(1).replaceAll('.0', '')} KG',
                          style: AppFonts.barlowCondensed(
                            fontSize: 18,
                            color: renk,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        IconButton(
                          icon: Icon(
                            Icons.share_rounded,
                            size: 18,
                            color: context.mutedTextColor,
                          ),
                          tooltip: 'PR Paylaş',
                          onPressed: () {
                            final isPremium =
                                widget.profile?.isPremium ?? false;
                            if (!isPremium) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PremiumPaywallScreen(uid: uid),
                                ),
                              );
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PrStoryGeneratorScreen(
                                  hareketAdi: ex,
                                  prKilo: weight,
                                  userDisplayName: adSoyad,
                                  userRank: rutbe,
                                  userPhotoUrl: photoUrl,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Color _getKasGrubuColor(String kasGrubu) {
    switch (kasGrubu) {
      case 'Göğüs':
        return const Color(0xFF42A5F5);
      case 'Sırt':
        return const Color(0xFFAB47BC);
      case 'Bacak':
        return const Color(0xFF66BB6A);
      case 'Omuz':
        return const Color(0xFFFFCA28);
      case 'Biceps':
        return const Color(0xFFFF7043);
      case 'Triceps':
        return const Color(0xFF5C6BC0);
      case 'Karın':
        return const Color(0xFF26A69A);
      case 'Kardiyo':
        return const Color(0xFFEC407A);
      case 'Kalistenik':
        return const Color(0xFF78909C);
      default:
        return context.secondaryColor;
    }
  }

  IconData _getKasGrubuIcon(String kasGrubu) {
    switch (kasGrubu) {
      case 'Göğüs':
        return Icons.fitness_center_rounded;
      case 'Sırt':
        return Icons.sports_gymnastics_rounded;
      case 'Bacak':
        return Icons.directions_walk_rounded;
      case 'Omuz':
        return Icons.fitness_center_rounded;
      case 'Biceps':
      case 'Triceps':
        return Icons.bolt_rounded;
      case 'Karın':
        return Icons.accessibility_new_rounded;
      case 'Kardiyo':
        return Icons.directions_run_rounded;
      case 'Kalistenik':
        return Icons.sports_gymnastics_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }
}

class KiloGrafigi extends StatelessWidget {
  final List<Map<String, dynamic>> gecmis;
  const KiloGrafigi({super.key, required this.gecmis});

  String _formatTarih(DateTime dt) {
    final gun = dt.day.toString().padLeft(2, '0');
    final ay = dt.month.toString().padLeft(2, '0');
    final yil = dt.year;
    final saat = dt.hour.toString().padLeft(2, '0');
    final dakika = dt.minute.toString().padLeft(2, '0');
    return '$gun.$ay.$yil $saat:$dakika';
  }

  @override
  Widget build(BuildContext context) {
    if (gecmis.isEmpty) return const SizedBox.shrink();

    final kronolojikGecmis = gecmis.reversed.toList();
    final weights =
        kronolojikGecmis.map((e) => (e['kilo'] as num).toDouble()).toList();
    final dates = kronolojikGecmis.map((e) {
      final t = e['tarih'];
      if (t is String) return DateTime.tryParse(t) ?? DateTime.now();
      if (t is DateTime) return t;
      return DateTime.now();
    }).toList();

    String trendText = 'Strateji Belirleniyor...';
    String degisimText = '';
    Color trendColor = context.mutedTextColor;
    IconData trendIcon = Icons.linear_scale_rounded;

    if (weights.length >= 2) {
      final double sonKilo = weights.last;
      final double oncekiKilo = weights[weights.length - 2];
      final double fark = sonKilo - oncekiKilo;

      if (fark > 0) {
        trendText = 'Hacim Artışı';
        degisimText = '+${fark.toStringAsFixed(1)} kg';
        trendColor = context.secondaryColor;
        trendIcon = Icons.trending_up_rounded;
      } else if (fark < 0) {
        trendText = 'Definasyon';
        degisimText = '${fark.toStringAsFixed(1)} kg';
        trendColor = context.primaryColor;
        trendIcon = Icons.trending_down_rounded;
      } else {
        trendText = 'Stabil Seviye';
        degisimText = '0 kg';
        trendColor = context.mutedTextColor;
        trendIcon = Icons.trending_flat_rounded;
      }
    }

    final listItems = gecmis.take(3).toList();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(trendIcon, color: trendColor, size: 18),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  trendText.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.barlowCondensed(
                    fontSize: 15,
                    color: trendColor,
                    letterSpacing: 1,
                  ),
                ),
              ),
              if (degisimText.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  degisimText,
                  style: AppFonts.barlowCondensed(
                    fontSize: 15,
                    color: trendColor,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          RepaintBoundary(
            child: SizedBox(
              height: 120,
              width: double.infinity,
              child: CustomPaint(
                painter: KiloGrafikPainter(
                  weights: weights,
                  dates: dates,
                  secondaryColor: context.secondaryColor,
                  primaryColor: context.primaryColor,
                  textColor: context.textColor,
                  textColor24: context.mutedTextColor,
                  textColor10: context.dividerColor,
                ),
              ),
            ),
          ),
          Divider(color: context.dividerColor, height: AppSpacing.xl),
          Text(
            'SON GÜNCELLEMELER',
            style: AppFonts.nunito(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: context.mutedTextColor,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: listItems.length,
            separatorBuilder: (context, index) =>
                Divider(color: context.dividerColor, height: 1),
            itemBuilder: (context, index) {
              final veri = listItems[index];
              final kilo = (veri['kilo'] as num?)?.toDouble() ?? 0.0;
              final t = veri['tarih'];
              final DateTime? tarih = t is String
                  ? DateTime.tryParse(t)
                  : (t is DateTime ? t : null);
              final String tarihStr =
                  tarih != null ? _formatTarih(tarih) : 'Bilinmeyen Tarih';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.scale_rounded,
                          color: context.secondaryColor,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '$kilo kg',
                          style: AppFonts.barlowCondensed(
                            fontSize: 16,
                            color: context.textColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      tarihStr,
                      style: AppFonts.nunito(
                        fontSize: 11,
                        color: context.mutedTextColor,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class KiloGrafikPainter extends CustomPainter {
  final List<double> weights;
  final List<DateTime> dates;
  final Color secondaryColor;
  final Color primaryColor;
  final Color textColor;
  final Color textColor24;
  final Color textColor10;

  KiloGrafikPainter({
    required this.weights,
    required this.dates,
    required this.secondaryColor,
    required this.primaryColor,
    required this.textColor,
    required this.textColor24,
    required this.textColor10,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.isEmpty) return;

    const double paddingX = 25.0;
    const double paddingY = 20.0;
    final double width = size.width;
    final double height = size.height;

    double maxWeight = weights.reduce((a, b) => a > b ? a : b);
    double minWeight = weights.reduce((a, b) => a < b ? a : b);

    if (maxWeight == minWeight) {
      maxWeight += 5;
      minWeight -= 5;
    } else {
      final diff = maxWeight - minWeight;
      maxWeight += diff * 0.2;
      minWeight -= diff * 0.2;
    }

    final int pointCount = weights.length;
    final List<Offset> points = [];

    for (int i = 0; i < pointCount; i++) {
      final double x = pointCount == 1
          ? width / 2
          : paddingX + i * (width - 2 * paddingX) / (pointCount - 1);
      final double y = height -
          paddingY -
          (weights[i] - minWeight) *
              (height - 2 * paddingY) /
              (maxWeight - minWeight);
      points.add(Offset(x, y));
    }

    final Paint gridPaint = Paint()
      ..color = textColor10
      ..strokeWidth = 1.0;

    for (int i = 0; i < 3; i++) {
      final double y = paddingY + i * (height - 2 * paddingY) / 2;
      canvas.drawLine(
        Offset(paddingX, y),
        Offset(width - paddingX, y),
        gridPaint,
      );
    }

    final Path path = Path();
    final Path fillPath = Path();

    if (points.length >= 2) {
      path.moveTo(points.first.dx, points.first.dy);
      fillPath.moveTo(points.first.dx, height - paddingY);
      fillPath.lineTo(points.first.dx, points.first.dy);

      for (int i = 0; i < points.length - 1; i++) {
        final p1 = points[i];
        final p2 = points[i + 1];
        final controlPoint1 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
        final controlPoint2 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p2.dy);

        path.cubicTo(
          controlPoint1.dx,
          controlPoint1.dy,
          controlPoint2.dx,
          controlPoint2.dy,
          p2.dx,
          p2.dy,
        );
        fillPath.cubicTo(
          controlPoint1.dx,
          controlPoint1.dy,
          controlPoint2.dx,
          controlPoint2.dy,
          p2.dx,
          p2.dy,
        );
      }
      fillPath.lineTo(points.last.dx, height - paddingY);
      fillPath.close();
    } else if (points.length == 1) {
      final p = points.first;
      path.moveTo(p.dx - 20, p.dy);
      path.lineTo(p.dx + 20, p.dy);
    }

    if (points.length >= 2) {
      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            secondaryColor.withValues(alpha: 0.16),
            primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTRB(0, paddingY, 0, height - paddingY))
        ..style = PaintingStyle.fill;

      canvas.drawPath(fillPath, fillPaint);
    }

    final Paint linePaint = Paint()
      ..color = secondaryColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, linePaint);

    final Paint outerDotPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final Paint innerDotPaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.fill;

    final TextPainter textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    for (int i = 0; i < points.length; i++) {
      final p = points[i];

      canvas.drawCircle(p, 4.5, outerDotPaint);
      canvas.drawCircle(p, 2.0, innerDotPaint);

      textPainter.text = TextSpan(
        text: '${weights[i].toStringAsFixed(1)} kg',
        style: AppFonts.barlowCondensed(
          color: textColor,
          fontSize: 11,
          letterSpacing: 0.5,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, p.dy - 18),
      );

      final String dateStr = '${dates[i].day}.${dates[i].month}';
      textPainter.text = TextSpan(
        text: dateStr,
        style: AppFonts.nunito(
          color: textColor24,
          fontSize: 9,
          fontWeight: FontWeight.w600,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, height - paddingY + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant KiloGrafikPainter oldDelegate) {
    if (weights.length != oldDelegate.weights.length ||
        secondaryColor != oldDelegate.secondaryColor ||
        primaryColor != oldDelegate.primaryColor ||
        textColor != oldDelegate.textColor) {
      return true;
    }
    for (int i = 0; i < weights.length; i++) {
      if (weights[i] != oldDelegate.weights[i] ||
          dates[i] != oldDelegate.dates[i]) {
        return true;
      }
    }
    return false;
  }
}
