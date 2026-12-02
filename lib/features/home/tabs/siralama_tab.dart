import 'dart:convert';

import 'package:astralift/core/constants/exercise_library.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/models/user_profile.dart';
import 'package:astralift/core/services/auth_service.dart';
import 'package:astralift/core/services/database_service.dart';
import 'package:astralift/core/services/rank_service.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/utils/app_logger.dart';
import 'package:astralift/core/utils/screen_logger.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../premium/premium_paywall_screen.dart';
import '../widgets/pr_story_generator_screen.dart';

List<Map<String, String>> get _tumHareketler {
  final list = <Map<String, String>>[];
  ExerciseLibrary.kasHareketleri.forEach((kas, hareketler) {
    for (final h in hareketler) {
      list.add({
        'ad': h['ad'] as String,
        'kas': kas,
      });
    }
  });
  return list;
}

const List<String> _kasGruplari = [
  'Tümü',
  'Rütbe',
  'Göğüs',
  'Sırt',
  'Bacak',
  'Omuz',
  'Biceps',
  'Triceps',
  'Karın',
  'Kardiyo',
  'Kalistenik',
];

class SiralamaTab extends StatefulWidget {
  final UserProfile? profile;
  const SiralamaTab({super.key, this.profile});

  @override
  State<SiralamaTab> createState() => _SiralamaTabState();
}

class _SiralamaTabState extends State<SiralamaTab> with ScreenLogger {
  @override
  String get screenTag => 'SiralamaTab';

  final String? _currentUid = AuthService().currentUser?.uid;
  String _secilenKas = 'Tümü';
  late Future<List<Map<String, dynamic>>> _prFuture;

  @override
  void initState() {
    super.initState();
    _prFuture = DatabaseService().getAllUsersPRRecords();
  }

  void _refresh() {
    HapticFeedback.lightImpact();
    AppLogger.action('SiralamaTab', 'Sıralama yenileniyor');
    setState(() {
      _prFuture = DatabaseService().getAllUsersPRRecords();
    });
  }

  Color _kasRengi(String kas) {
    switch (kas) {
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
      case 'Rütbe':
        return const Color(0xFFE040FB);
      default:
        return context.secondaryColor;
    }
  }

  IconData _kasIkonu(String kas) {
    switch (kas) {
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
      case 'Rütbe':
        return Icons.emoji_events_rounded;
      default:
        return Icons.fitness_center_rounded;
    }
  }

  List<Map<String, dynamic>> _exerciseRanking(
    List<Map<String, dynamic>> allUsers,
    String hareketAdi,
  ) {
    final result = <Map<String, dynamic>>[];
    for (final u in allUsers) {
      final prs = u['prRecords'] as Map<String, double>;
      final kilo = prs[hareketAdi] ?? 0;
      if (kilo <= 0) continue;
      result.add({
        'uid': u['uid'],
        'displayName': u['displayName'],
        'currentRank': u['currentRank'],
        'photoUrl': u['photoUrl'],
        'maxKilo': kilo,
        'isPremium': u['isPremium'] as bool? ?? false,
      });
    }
    result.sort(
      (a, b) => (b['maxKilo'] as double).compareTo(a['maxKilo'] as double),
    );
    return result;
  }

  String _kiloStr(double kilo) =>
      kilo == kilo.toInt() ? '${kilo.toInt()} kg' : '$kilo kg';

  int _benimSiram(List<Map<String, dynamic>> ranking) {
    for (int i = 0; i < ranking.length; i++) {
      if (ranking[i]['uid'] == _currentUid) return i + 1;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        _buildKasFilter(),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _prFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const AppLoadingView();
              }

              final error = snapshot.error;
              if (snapshot.hasError && error != null) {
                final failure = AppFailure.fromException(error);
                return AppErrorState(
                  title: 'Sıralama yüklenemedi',
                  message: failure.message,
                  onRetry: _refresh,
                );
              }

              final allUsers = snapshot.data ?? [];

              if (_secilenKas == 'Rütbe') {
                if (allUsers.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.emoji_events_outlined,
                    title: 'Henüz sporcu yok',
                    subtitle: 'Sıralama verileri henüz oluşmadı.',
                    actionLabel: 'Yenile',
                    onAction: _refresh,
                  );
                }

                final rankedUsers = List<Map<String, dynamic>>.from(allUsers);
                rankedUsers.sort((a, b) {
                  final rankA = a['peakRank'] as String? ?? 'Bronze 1';
                  final rankB = b['peakRank'] as String? ?? 'Bronze 1';
                  final idxA =
                      RankService.ranks.indexWhere((r) => r['name'] == rankA);
                  final idxB =
                      RankService.ranks.indexWhere((r) => r['name'] == rankB);
                  if (idxB != idxA) {
                    return idxB.compareTo(idxA);
                  }
                  final volA = a['currentSeasonVolume'] as double? ?? 0.0;
                  final volB = b['currentSeasonVolume'] as double? ?? 0.0;
                  return volB.compareTo(volA);
                });

                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    MediaQuery.of(context).padding.bottom + 96,
                  ),
                  itemCount: rankedUsers.length,
                  itemBuilder: (ctx, i) {
                    final user = rankedUsers[i];
                    return _buildRutbeSiralamaKarti(user, i + 1);
                  },
                );
              }

              final filteredExercises = _secilenKas == 'Tümü'
                  ? _tumHareketler
                  : _tumHareketler
                      .where((e) => e['kas'] == _secilenKas)
                      .toList();

              final competitions = <Map<String, dynamic>>[];
              for (final ex in filteredExercises) {
                final ad = ex['ad'] ?? '';
                final ranking = _exerciseRanking(allUsers, ad);
                competitions.add({
                  'hareket': ex,
                  'ranking': ranking,
                  'benimSira': _benimSiram(ranking),
                });
              }

              competitions.sort((a, b) {
                final aLen = (a['ranking'] as List).length;
                final bLen = (b['ranking'] as List).length;
                return bLen.compareTo(aLen);
              });

              if (competitions.isEmpty) {
                return const AppEmptyState(
                  icon: Icons.leaderboard_outlined,
                  title: 'Kategori boş',
                  subtitle: 'Bu kategoride listelenecek hareket bulunamadı.',
                );
              }

              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  MediaQuery.of(context).padding.bottom + 96,
                ),
                itemCount: competitions.length,
                itemBuilder: (ctx, i) => _buildYarismaKarti(competitions[i]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        MediaQuery.of(context).padding.top + AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      color: context.cardColor,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIRALAMALAR',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.barlowCondensed(
                    fontSize: 30,
                    color: context.textColor,
                    letterSpacing: 1.8,
                  ),
                ),
                Text(
                  'Her egzersizde en iyisi kim?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.nunito(
                    fontSize: 12,
                    color: context.mutedTextColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Material(
            color: context.surfaceElevatedColor,
            shape: CircleBorder(
              side: BorderSide(
                color: context.surfaceBorderColor,
                width: AppColors.hairlineBorderWidth,
              ),
            ),
            child: InkWell(
              onTap: _refresh,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 38,
                height: 38,
                child: Icon(
                  Icons.refresh_rounded,
                  color: context.textColor,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKasFilter() {
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        border: Border(
          bottom: BorderSide(
            color: context.surfaceBorderColor,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: SizedBox(
        height: 36,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.screenHorizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: _kasGruplari.length,
          itemBuilder: (ctx, i) {
            final kas = _kasGruplari[i];
            final secili = kas == _secilenKas;
            final renk = kas == 'Tümü' ? context.primaryColor : _kasRengi(kas);

            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _secilenKas = kas);
              },
              child: AnimatedContainer(
                duration: AppDurations.fast,
                curve: AppDurations.standardCurve,
                margin: const EdgeInsets.only(right: AppSpacing.sm),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  borderRadius: AppRadius.mdBorder,
                  color: secili ? renk : context.surfaceElevatedColor,
                  border: Border.all(
                    color: secili ? renk : context.surfaceBorderColor,
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                child: Center(
                  child: Text(
                    kas.toUpperCase(),
                    style: AppFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: secili ? Colors.white : context.textColor,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildYarismaKarti(Map<String, dynamic> comp) {
    final hareket = comp['hareket'] as Map<String, String>;
    final ranking = comp['ranking'] as List<Map<String, dynamic>>;
    final benimSira = comp['benimSira'] as int;
    final kasAdi = hareket['kas'] ?? '';
    final hareketAdi = hareket['ad'] ?? '';
    final renk = _kasRengi(kasAdi);
    final katilimci = ranking.length;
    final leader = ranking.isNotEmpty ? ranking[0] : null;
    final benimKilo = benimSira > 0
        ? (ranking[benimSira - 1]['maxKilo'] as double)
        : 0.0;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderColor: katilimci > 0
          ? renk.withValues(alpha: 0.25)
          : context.surfaceBorderColor,
      onTap: () => _showDetailSheet(hareket, ranking, renk),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: renk.withValues(alpha: 0.12),
                  border: Border.all(
                    color: renk.withValues(alpha: 0.3),
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                child: Icon(
                  _kasIkonu(kasAdi),
                  color: renk,
                  size: 18,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hareketAdi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: context.textColor,
                      ),
                    ),
                    Text(
                      kasAdi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.nunito(
                        fontSize: 11,
                        color: renk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                  color: katilimci > 0
                      ? renk.withValues(alpha: 0.12)
                      : context.surfaceElevatedColor,
                  border: Border.all(
                    color: katilimci > 0
                        ? renk.withValues(alpha: 0.3)
                        : context.surfaceBorderColor,
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                child: Text(
                  katilimci > 0 ? '$katilimci kişi' : 'İlk ol',
                  style: AppFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: katilimci > 0 ? renk : context.mutedTextColor,
                  ),
                ),
              ),
            ],
          ),
          if (katilimci > 0 && leader != null) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(color: context.dividerColor, height: 1),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.emoji_events_rounded,
                        size: 16,
                        color: context.warningColor,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LİDER',
                              style: AppFonts.nunito(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: context.mutedTextColor,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '${((leader['displayName'] as String?) ?? 'Sporcu').split(' ').first} · ${_kiloStr(leader['maxKilo'] as double)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.nunito(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.textColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: context.dividerColor,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'SENİN SIRAN',
                      style: AppFonts.nunito(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: context.mutedTextColor,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (benimSira > 0)
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '#$benimSira',
                              style: AppFonts.barlowCondensed(
                                fontSize: 19,
                                color: renk,
                                letterSpacing: 0.8,
                              ),
                            ),
                            TextSpan(
                              text: '  ${_kiloStr(benimKilo)}',
                              style: AppFonts.nunito(
                                fontSize: 11,
                                color: context.mutedTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'Katılmadın',
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: context.mutedTextColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Bu sıralamada henüz kimse yok. İlk kilo giren lider olur.',
              style: AppFonts.nunito(
                fontSize: 12,
                color: context.mutedTextColor,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Sıralamayı gör',
                style: AppFonts.nunito(
                  fontSize: 11,
                  color: renk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                color: renk,
                size: 16,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRutbeSiralamaKarti(Map<String, dynamic> user, int sira) {
    final uid = user['uid'] as String? ?? '';
    final displayName = user['displayName'] as String? ?? 'Sporcu';
    final peakRank = user['peakRank'] as String? ?? 'Bronze 1';
    final seasonVolume = user['currentSeasonVolume'] as double? ?? 0.0;
    final benimBurada = uid == _currentUid;
    final rankColor = RankService.getRankColor(peakRank);
    final rankGradient = RankService.getRankGradient(peakRank);
    final isPremium = user['isPremium'] as bool? ?? false;
    final premiumColor = context.warningColor;

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      borderColor: isPremium
          ? premiumColor.withValues(alpha: 0.65)
          : (benimBurada
              ? rankColor.withValues(alpha: 0.6)
              : context.surfaceBorderColor),
      borderWidth: isPremium || benimBurada ? 1.5 : AppColors.hairlineBorderWidth,
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '$sira.',
              style: AppFonts.barlowCondensed(
                fontSize: sira <= 3 ? 21 : 16,
                color: sira <= 3 ? rankColor : context.mutedTextColor,
                letterSpacing: 0.8,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: rankGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: ClipOval(
              child: _buildAvatarImage(
                user['photoUrl'] as String?,
                displayName,
                Colors.white,
                context,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isPremium) ...[
                      Icon(
                        Icons.workspace_premium_rounded,
                        color: premiumColor,
                        size: 15,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Expanded(
                      child: Text(
                        benimBurada ? '$displayName (Sen)' : displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isPremium
                              ? premiumColor
                              : (benimBurada ? rankColor : context.textColor),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.smBorder,
                    color: rankColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: rankColor.withValues(alpha: 0.25),
                      width: AppColors.hairlineBorderWidth,
                    ),
                  ),
                  child: Text(
                    isPremium
                        ? 'EN YÜKSEK: $peakRank · PRO'
                        : 'EN YÜKSEK: $peakRank',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.nunito(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: rankColor,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'SEZON HACMİ',
                    style: AppFonts.nunito(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: context.mutedTextColor,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    RankService.formatVolume(seasonVolume),
                    style: AppFonts.barlowCondensed(
                      fontSize: 17,
                      color: context.textColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              if (benimBurada) ...[
                const SizedBox(width: AppSpacing.sm),
                InkWell(
                  onTap: () {
                    if (!isPremium) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PremiumPaywallScreen(uid: _currentUid ?? ''),
                        ),
                      );
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PrStoryGeneratorScreen(
                          hareketAdi: 'RÜTBE',
                          prKilo: seasonVolume,
                          userDisplayName: displayName,
                          userRank: peakRank,
                          userPhotoUrl: user['photoUrl'] as String?,
                          isRankShare: true,
                        ),
                      ),
                    );
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rankColor.withValues(alpha: 0.14),
                      border: Border.all(
                        color: rankColor.withValues(alpha: 0.3),
                        width: AppColors.hairlineBorderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.share_rounded,
                      size: 15,
                      color: rankColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showDetailSheet(
    Map<String, String> hareket,
    List<Map<String, dynamic>> ranking,
    Color renk,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _DetailSheet(
        hareket: hareket,
        ranking: ranking,
        renk: renk,
        currentUid: _currentUid,
      ),
    );
  }
}

class _DetailSheet extends StatelessWidget {
  final Map<String, String> hareket;
  final List<Map<String, dynamic>> ranking;
  final Color renk;
  final String? currentUid;

  const _DetailSheet({
    required this.hareket,
    required this.ranking,
    required this.renk,
    required this.currentUid,
  });

  String _kiloStr(double kilo) =>
      kilo == kilo.toInt() ? '${kilo.toInt()} kg' : '$kilo kg';

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final premiumColor = context.warningColor;

    return Container(
      height: screenH * 0.75,
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
        border: Border(
          top: BorderSide(
            color: context.surfaceBorderColor,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: AppRadius.pillBorder,
                color: context.mutedTextColor.withValues(alpha: 0.35),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: renk.withValues(alpha: 0.14),
                    border: Border.all(
                      color: renk.withValues(alpha: 0.35),
                      width: AppColors.hairlineBorderWidth,
                    ),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: renk,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (hareket['ad'] ?? '').toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.barlowCondensed(
                          fontSize: 24,
                          color: context.textColor,
                          letterSpacing: 1.6,
                        ),
                      ),
                      Text(
                        '${ranking.length} kişi yarışıyor',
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
          ),
          Divider(color: context.dividerColor, height: 1),
          Expanded(
            child: ranking.isEmpty
                ? const AppEmptyState(
                    icon: Icons.fitness_center_rounded,
                    title: 'Henüz kimse yok',
                    subtitle: 'Bu egzersizde kilo girerek ilk lider sen ol.',
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      MediaQuery.of(context).padding.bottom + AppSpacing.lg,
                    ),
                    itemCount: ranking.length,
                    itemBuilder: (ctx, i) {
                      final k = ranking[i];
                      final benimBurada = k['uid'] == currentUid;
                      final maxKilo = k['maxKilo'] as double;
                      final ad = k['displayName'] as String? ?? 'Sporcu';
                      final rutbe = k['currentRank'] as String? ?? 'Bronze 1';
                      final sira = i + 1;
                      final isPremium = k['isPremium'] as bool? ?? false;

                      return AppCard(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        backgroundColor: isPremium
                            ? premiumColor.withValues(alpha: 0.06)
                            : (benimBurada
                                ? renk.withValues(alpha: 0.08)
                                : context.scaffoldBackgroundColor),
                        borderColor: isPremium
                            ? premiumColor.withValues(alpha: 0.65)
                            : (benimBurada
                                ? renk.withValues(alpha: 0.45)
                                : context.surfaceBorderColor),
                        borderWidth: isPremium || benimBurada
                            ? 1.5
                            : AppColors.hairlineBorderWidth,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 32,
                              child: Text(
                                '$sira.',
                                style: AppFonts.barlowCondensed(
                                  fontSize: sira <= 3 ? 20 : 16,
                                  color: sira <= 3
                                      ? renk
                                      : context.mutedTextColor,
                                  letterSpacing: 0.8,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: renk.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: renk.withValues(alpha: 0.3),
                                  width: AppColors.hairlineBorderWidth,
                                ),
                              ),
                              child: ClipOval(
                                child: _buildAvatarImage(
                                  k['photoUrl'] as String?,
                                  ad,
                                  renk,
                                  context,
                                  size: 36,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (isPremium) ...[
                                        Icon(
                                          Icons.workspace_premium_rounded,
                                          color: premiumColor,
                                          size: 14,
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                      ],
                                      Expanded(
                                        child: Text(
                                          benimBurada ? '$ad (Sen)' : ad,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppFonts.nunito(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: isPremium
                                                ? premiumColor
                                                : (benimBurada
                                                    ? renk
                                                    : context.textColor),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    isPremium ? '$rutbe · PRO' : rutbe,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppFonts.nunito(
                                      fontSize: 10,
                                      color: RankService.getRankColor(rutbe),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _kiloStr(maxKilo),
                                  style: AppFonts.barlowCondensed(
                                    fontSize: 21,
                                    color:
                                        benimBurada ? renk : context.textColor,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                if (benimBurada) ...[
                                  const SizedBox(width: AppSpacing.sm),
                                  InkWell(
                                    onTap: () {
                                      if (!isPremium) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                PremiumPaywallScreen(
                                              uid: currentUid ?? '',
                                            ),
                                          ),
                                        );
                                        return;
                                      }
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PrStoryGeneratorScreen(
                                            hareketAdi: hareket['ad'] ??
                                                'Bilinmeyen Egzersiz',
                                            prKilo: maxKilo,
                                            userDisplayName: ad,
                                            userRank: rutbe,
                                            userPhotoUrl:
                                                k['photoUrl'] as String?,
                                          ),
                                        ),
                                      );
                                    },
                                    customBorder: const CircleBorder(),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: renk.withValues(alpha: 0.14),
                                        border: Border.all(
                                          color: renk.withValues(alpha: 0.3),
                                          width: AppColors.hairlineBorderWidth,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.share_rounded,
                                        size: 15,
                                        color: renk,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

Widget _buildAvatarImage(
  String? photoUrl,
  String ad,
  Color textColor,
  BuildContext context, {
  double size = 40,
  double fontSize = 18,
}) {
  Widget fallback = Center(
    child: Text(
      ad.isNotEmpty ? ad[0].toUpperCase() : '?',
      style: AppFonts.barlowCondensed(
        fontSize: fontSize,
        color: textColor,
      ),
    ),
  );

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
        AppLogger.warn('SiralamaTab', 'Avatar base64 decode hatası', e);
      }
    } else {
      return Image.network(
        photoUrl,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
  }
  return fallback;
}
