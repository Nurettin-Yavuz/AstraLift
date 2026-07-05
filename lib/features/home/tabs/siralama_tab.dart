import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/screen_logger.dart';
import '../../../core/constants/exercise_library.dart';
import '../widgets/pr_story_generator_screen.dart';
import '../../premium/premium_paywall_screen.dart';

// ─────────────────────────────────────────────────────────────
// All exercises dynamically loaded from ExerciseLibrary
// ─────────────────────────────────────────────────────────────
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
    AppLogger.action('SiralamaTab', 'Sıralama yenileniyor');
    setState(() {
      _prFuture = DatabaseService().getAllUsersPRRecords();
    });
  }

  Color _kasRengi(String kas) {
    switch (kas) {
      case 'Göğüs':   return const Color(0xFF42A5F5);
      case 'Sırt':    return const Color(0xFFAB47BC);
      case 'Bacak':   return const Color(0xFF66BB6A);
      case 'Omuz':    return const Color(0xFFFFCA28);
      case 'Biceps':  return const Color(0xFFFF7043);
      case 'Triceps': return const Color(0xFF5C6BC0);
      case 'Karın':   return const Color(0xFF26A69A);
      case 'Kardiyo': return const Color(0xFFEC407A);
      case 'Kalistenik': return const Color(0xFF78909C);
      case 'Rütbe':   return const Color(0xFFE040FB);
      default:        return const Color(0xFF42A5F5);
    }
  }

  IconData _kasIkonu(String kas) {
    switch (kas) {
      case 'Göğüs':   return Icons.fitness_center_rounded;
      case 'Sırt':    return Icons.sports_gymnastics_rounded;
      case 'Bacak':   return Icons.directions_walk_rounded;
      case 'Omuz':    return Icons.fitness_center_rounded;
      case 'Biceps':
      case 'Triceps': return Icons.bolt_rounded;
      case 'Karın':   return Icons.accessibility_new_rounded;
      case 'Kardiyo': return Icons.directions_run_rounded;
      case 'Kalistenik': return Icons.sports_gymnastics_rounded;
      case 'Rütbe':   return Icons.emoji_events_rounded;
      default:        return Icons.fitness_center_rounded;
    }
  }

  // Compute per-exercise leaderboard from all users' PR data (in memory)
  List<Map<String, dynamic>> _exerciseRanking(
      List<Map<String, dynamic>> allUsers, String hareketAdi) {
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
    result.sort((a, b) =>
        (b['maxKilo'] as double).compareTo(a['maxKilo'] as double));
    return result;
  }

  String _kiloStr(double kilo) =>
      kilo == kilo.toInt() ? '${kilo.toInt()} kg' : '$kilo kg';

  // User's rank in an exercise leaderboard (1-based), 0 = not in list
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
        // ── HEADER ──
        _buildHeader(),

        // ── KAS GRUBU FİLTRE ──
        _buildKasFilter(),

        // ── YARIŞMA KARTLARI ──
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _prFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: CircularProgressIndicator(
                    color: context.primaryColor,
                    strokeWidth: 2,
                  ),
                );
              }

              final allUsers = snapshot.data ?? [];

              if (_secilenKas == 'Rütbe') {
                final rankedUsers = List<Map<String, dynamic>>.from(allUsers);
                rankedUsers.sort((a, b) {
                  final rankA = a['peakRank'] as String? ?? 'Bronze 1';
                  final rankB = b['peakRank'] as String? ?? 'Bronze 1';
                  final idxA = RankService.ranks.indexWhere((r) => r['name'] == rankA);
                  final idxB = RankService.ranks.indexWhere((r) => r['name'] == rankB);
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
                      16, 12, 16, MediaQuery.of(context).padding.bottom + 90),
                  itemCount: rankedUsers.length,
                  itemBuilder: (ctx, i) {
                    final user = rankedUsers[i];
                    return _buildRutbeSiralamaKarti(user, i + 1);
                  },
                );
              }

              // Filter exercises by muscle group
              final filteredExercises = _secilenKas == 'Tümü'
                  ? _tumHareketler
                  : _tumHareketler
                      .where((e) => e['kas'] == _secilenKas)
                      .toList();

              // Build competitions with at least 1 participant
              final competitions = <Map<String, dynamic>>[];
              for (final ex in filteredExercises) {
                final ranking =
                    _exerciseRanking(allUsers, ex['ad']!);
                // Show all exercises; empty ones shown with a "join" CTA
                competitions.add({
                  'hareket': ex,
                  'ranking': ranking,
                  'benimSira': _benimSiram(ranking),
                });
              }

              // Sort: exercises with participants first
              competitions.sort((a, b) {
                final aLen = (a['ranking'] as List).length;
                final bLen = (b['ranking'] as List).length;
                return bLen.compareTo(aLen);
              });

              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    16, 12, 16, MediaQuery.of(context).padding.bottom + 90),
                itemCount: competitions.length,
                itemBuilder: (ctx, i) {
                  final comp = competitions[i];
                  return _buildYarismaKarti(comp);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 16, 20, 16),
      decoration: BoxDecoration(
        color: context.cardColor,
        border: Border(
          bottom: BorderSide(
            color: context.textColor10,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SIRALAMALAR',
                  style: AppFonts.barlowCondensed(
                    fontSize: 32,
                    color: context.textColor,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  'Her egzersizde en iyisi kim?',
                  style: AppFonts.nunito(
                    fontSize: 12,
                    color: context.textColor30,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _refresh,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.textColor05,
                border: Border.all(
                    color: context.textColor10),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: context.textColor38,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  Widget _buildKasFilter() {
    return Container(
      color: context.cardColor,
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: SizedBox(
        height: 48,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          physics: const BouncingScrollPhysics(),
          itemCount: _kasGruplari.length,
          itemBuilder: (ctx, i) {
            final kas = _kasGruplari[i];
            final secili = kas == _secilenKas;
            final renk = kas == 'Tümü'
                ? context.primaryColor
                : _kasRengi(kas);
            return GestureDetector(
              onTap: () => setState(() => _secilenKas = kas),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: secili
                      ? renk
                      : renk.withValues(alpha: 0.08),
                  border: Border.all(
                    color: secili
                        ? renk
                        : renk.withValues(alpha: 0.25),
                  ),
                  boxShadow: secili
                      ? [
                          BoxShadow(
                            color: renk.withValues(alpha: 0.35),
                            blurRadius: 8,
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: Text(
                    kas.toUpperCase(),
                    style: AppFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: secili
                          ? Colors.white
                          : renk.withValues(alpha: 0.8),
                      letterSpacing: 1,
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

  // ─────────────────────────────────────────────────────────────
  Widget _buildYarismaKarti(Map<String, dynamic> comp) {
    final hareket = comp['hareket'] as Map<String, String>;
    final ranking = comp['ranking'] as List<Map<String, dynamic>>;
    final benimSira = comp['benimSira'] as int;
    final renk = _kasRengi(hareket['kas']!);
    final katilimci = ranking.length;
    final leader = ranking.isNotEmpty ? ranking[0] : null;
    final benimKilo = benimSira > 0
        ? (ranking[benimSira - 1]['maxKilo'] as double)
        : 0.0;

    return GestureDetector(
      onTap: () => _showDetailSheet(hareket, ranking, renk),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: context.cardColor,
          border: Border.all(
            color: katilimci > 0
                ? renk.withValues(alpha: 0.2)
                : context.textColor05,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Background glow
              if (katilimci > 0)
                Positioned(
                  right: -20,
                  top: -20,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: renk.withValues(alpha: 0.06),
                    ),
                  ),
                ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: icon + name + katılımcı sayısı
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: renk.withValues(alpha: 0.12),
                            border: Border.all(
                              color: renk.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(
                            _kasIkonu(hareket['kas']!),
                            color: renk,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hareket['ad']!,
                                style: AppFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.textColor,
                                ),
                              ),
                              Text(
                                hareket['kas']!,
                                style: AppFonts.nunito(
                                  fontSize: 11,
                                  color: renk.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Participant count badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: katilimci > 0
                                ? renk.withValues(alpha: 0.12)
                                : context.textColor05,
                            border: Border.all(
                              color: katilimci > 0
                                  ? renk.withValues(alpha: 0.3)
                                  : context.textColor05,
                            ),
                          ),
                          child: Text(
                            katilimci > 0
                                ? '$katilimci kişi'
                                : 'İlk ol!',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: katilimci > 0
                                  ? renk
                                  : context.textColor24,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (katilimci > 0) ...[
                      const SizedBox(height: 14),
                      // Divider
                      Divider(
                        color: renk.withValues(alpha: 0.1),
                        height: 1,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          // Leader info
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.emoji_events_rounded,
                                    size: 16, color: Color(0xFFFFD600)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'LİDER',
                                        style: AppFonts.nunito(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: context.textColor30,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                      Text(
                                        '${(leader!['displayName'] as String).split(' ').first} — ${_kiloStr(leader['maxKilo'] as double)}',
                                        style: AppFonts.nunito(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: context.textColor,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // My rank
                          Container(
                            width: 1,
                            height: 36,
                            color: context.textColor05,
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'SENİN SIRAN',
                                style: AppFonts.nunito(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: context.textColor30,
                                  letterSpacing: 1.5,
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
                                          fontSize: 20,
                                          color: renk,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '  ${_kiloStr(benimKilo)}',
                                        style: AppFonts.nunito(
                                          fontSize: 11,
                                          color:
                                              context.textColor54,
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
                                    color: context.textColor24,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'Bu sıralamada henüz kimse yok. İlk kilo giren lider olur!',
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: context.textColor24,
                          height: 1.4,
                        ),
                      ),
                    ],

                    // "Detay" hint
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Sıralamayı gör',
                          style: AppFonts.nunito(
                            fontSize: 11,
                            color: renk.withValues(alpha: 0.6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: renk.withValues(alpha: 0.6),
                          size: 10,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  Widget _buildRutbeSiralamaKarti(Map<String, dynamic> user, int sira) {
    final uid = user['uid'] as String;
    final displayName = user['displayName'] as String;
    final peakRank = user['peakRank'] as String? ?? 'Bronze 1';
    final seasonVolume = user['currentSeasonVolume'] as double? ?? 0.0;
    final benimBurada = uid == _currentUid;

    final rankColor = RankService.getRankColor(peakRank);
    final rankGradient = RankService.getRankGradient(peakRank);

    final isPremium = user['isPremium'] as bool? ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: context.cardColor,
        border: Border.all(
          color: isPremium
              ? const Color(0xFFFFD700)
              : (benimBurada ? rankColor : rankColor.withValues(alpha: 0.15)),
          width: isPremium ? 2.0 : (benimBurada ? 1.5 : 1),
        ),
        boxShadow: isPremium ? [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: 1,
          )
        ] : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background glow for top ranks or current user
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: rankColor.withValues(alpha: 0.05),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // Sira / Rank Index
                  SizedBox(
                    width: 32,
                    child: Text(
                      '$sira.',
                      style: AppFonts.barlowCondensed(
                        fontSize: sira <= 3 ? 22 : 16,
                        color: sira <= 3 ? rankColor : context.textColor38,
                        letterSpacing: 1,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Avatar
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: rankGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: ClipOval(
                      child: _buildAvatarImage(user['photoUrl'] as String?, displayName, Colors.white, context),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Name + Peak Rank Badge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isPremium) ...[
                              const Icon(
                                Icons.workspace_premium_rounded,
                                color: Color(0xFFFFD700),
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: Text(
                                benimBurada ? '$displayName (Sen)' : displayName,
                                style: AppFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: isPremium
                                      ? const Color(0xFFFFD700)
                                      : (benimBurada ? rankColor : context.textColor),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6),
                                color: rankColor.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: rankColor.withValues(alpha: 0.25),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                isPremium ? 'EN YÜKSEK: $peakRank  PRO' : 'EN YÜKSEK: $peakRank',
                                style: AppFonts.nunito(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: rankColor,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Season Volume / Metrics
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
                              color: context.textColor30,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            RankService.formatVolume(seasonVolume),
                            style: AppFonts.barlowCondensed(
                              fontSize: 18,
                              color: context.textColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      if (benimBurada) ...[
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () {
                            final isPremium = user['isPremium'] as bool? ?? false;
                            if (!isPremium) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PremiumPaywallScreen(uid: _currentUid ?? ''),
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
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: rankColor.withValues(alpha: 0.15),
                              border: Border.all(
                                color: rankColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Icon(
                              Icons.share_rounded,
                              size: 16,
                              color: rankColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // DETAIL BOTTOM SHEET
  // ─────────────────────────────────────────────────────────────
  void _showDetailSheet(Map<String, String> hareket,
      List<Map<String, dynamic>> ranking, Color renk) {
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

// ─────────────────────────────────────────────────────────────
// DETAIL BOTTOM SHEET WIDGET
// ─────────────────────────────────────────────────────────────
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

  Color _rutbeRengi(String rutbe) {
    return RankService.getRankColor(rutbe);
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.75,
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Handle bar
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: context.textColor12,
              ),
            ),
          ),

          // Sheet header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: renk.withValues(alpha: 0.12),
                    border: Border.all(
                      color: renk.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: renk.withValues(alpha: 0.2),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.emoji_events_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hareket['ad']!.toUpperCase(),
                        style: AppFonts.barlowCondensed(
                          fontSize: 24,
                          color: context.textColor,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        '${ranking.length} kişi yarışıyor',
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: renk.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          Divider(color: renk.withValues(alpha: 0.12), height: 1),

          // Ranking list
          Expanded(
            child: ranking.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fitness_center_rounded,
                            size: 48, color: context.textColor38),
                        const SizedBox(height: 16),
                        Text(
                          'Henüz kimse yok',
                          style: AppFonts.barlowCondensed(
                            fontSize: 22,
                            color: context.textColor38,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Bu egzersizde kilo girerek ilk\nlider sen ol!',
                          style: AppFonts.nunito(
                            fontSize: 13,
                            color: context.textColor24,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        MediaQuery.of(context).padding.bottom + 20),
                    itemCount: ranking.length,
                    itemBuilder: (ctx, i) {
                      final k = ranking[i];
                      final benimBurada = k['uid'] == currentUid;
                      final maxKilo = k['maxKilo'] as double;
                      final ad = k['displayName'] as String;
                      final rutbe =
                          k['currentRank'] as String? ?? 'Bronze 1';
                      final sira = i + 1;

                      final medalEmoji = '$sira.';

                      final isPremium = k['isPremium'] as bool? ?? false;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: isPremium
                              ? const Color(0xFFFFD700).withValues(alpha: 0.05)
                              : (benimBurada
                                  ? renk.withValues(alpha: 0.08)
                                  : context.scaffoldBackgroundColor),
                          border: Border.all(
                            color: isPremium
                                ? const Color(0xFFFFD700)
                                : (benimBurada
                                    ? renk.withValues(alpha: 0.4)
                                    : sira <= 3
                                        ? context.textColor10
                                        : context.textColor05),
                            width: isPremium ? 2.0 : (benimBurada ? 1.5 : 1),
                          ),
                          boxShadow: isPremium
                              ? [
                                  BoxShadow(
                                    color: const Color(0xFFFFD700).withValues(alpha: 0.12),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : (benimBurada
                                  ? [
                                      BoxShadow(
                                        color: renk.withValues(alpha: 0.12),
                                        blurRadius: 16,
                                      ),
                                    ]
                                  : []),
                        ),
                        child: Row(
                          children: [
                            // Medal / rank
                            SizedBox(
                              width: 38,
                              child: Text(
                                medalEmoji,
                                style: AppFonts.barlowCondensed(
                                  fontSize: sira <= 3 ? 20 : 16,
                                  color: context.textColor38,
                                  letterSpacing: 1,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Avatar
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: renk.withValues(alpha: 0.1),
                                border: Border.all(
                                  color: renk.withValues(alpha: 0.3),
                                ),
                              ),
                              child: ClipOval(
                                child: _buildAvatarImage(k['photoUrl'] as String?, ad, renk, context, size: 36, fontSize: 16),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Name + rank
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (isPremium) ...[
                                        const Icon(
                                          Icons.workspace_premium_rounded,
                                          color: Color(0xFFFFD700),
                                          size: 15,
                                        ),
                                        const SizedBox(width: 4),
                                      ],
                                      Expanded(
                                        child: Text(
                                          benimBurada ? '$ad (Sen)' : ad,
                                          style: AppFonts.nunito(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: isPremium
                                                ? const Color(0xFFFFD700)
                                                : (benimBurada ? renk : context.textColor),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        isPremium ? '$rutbe  PRO' : rutbe,
                                        style: AppFonts.nunito(
                                          fontSize: 10,
                                          color: _rutbeRengi(rutbe),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Max weight
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _kiloStr(maxKilo),
                                  style: AppFonts.barlowCondensed(
                                    fontSize: 22,
                                    color:
                                        benimBurada ? renk : context.textColor,
                                    letterSpacing: 1,
                                  ),
                                ),
                                if (benimBurada) ...[
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {
                                      final isPremium = k['isPremium'] as bool? ?? false;
                                      if (!isPremium) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PremiumPaywallScreen(uid: currentUid ?? ''),
                                          ),
                                        );
                                        return;
                                      }
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => PrStoryGeneratorScreen(
                                            hareketAdi: hareket['ad'] ?? 'Bilinmeyen Egzersiz',
                                            prKilo: maxKilo,
                                            userDisplayName: ad,
                                            userRank: rutbe,
                                            userPhotoUrl: k['photoUrl'] as String?,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: renk.withValues(alpha: 0.15),
                                        border: Border.all(
                                          color: renk.withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.share_rounded,
                                        size: 16,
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
