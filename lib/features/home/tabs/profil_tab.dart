import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:convert';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/rank_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_logger.dart';
import '../../profile/profil_ayarlari_ekrani.dart';
import '../../profile/geri_bildirim_ekrani.dart';
import '../../../core/constants/exercise_library.dart';
import '../../../core/models/exercise_log.dart';
import '../widgets/pr_story_generator_screen.dart';
import '../../premium/premium_paywall_screen.dart';

class ProfilTab extends StatelessWidget {
  final UserProfile? profile;
  const ProfilTab({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final adSoyad = profile?.displayName ?? user?.displayName ?? 'Sporcu';
    final eposta = profile?.email ?? user?.email ?? '';
    
    // Sezon & Rütbe verileri
    final rutbe = profile?.currentRank ?? 'Bronze 1';
    final renk = RankService.getRankColor(rutbe);
    final currentVolume = profile?.currentSeasonVolume ?? 0.0;
    final progress = RankService.progressToNextRank(rutbe, currentVolume);
    final nextRank = RankService.getNextRank(rutbe);
    final volumeToNext = RankService.volumeToNextRank(rutbe, currentVolume);
    final currentSeason = profile?.currentSeason ?? RankService.getCurrentSeasonId();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // ── PROFİL HEADER ──
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 30, 20, 32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  renk.withValues(alpha: 0.12),
                  context.scaffoldBackgroundColor,
                ],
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
                        icon: Icon(Icons.chat_bubble_outline_rounded, color: context.textColor70),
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
                        icon: Icon(Icons.settings_outlined, color: context.textColor70),
                        tooltip: 'Profil Ayarları',
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => ProfilAyarlariEkrani(profile: profile),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Avatar büyük
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [context.secondaryColor, context.primaryColor],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: renk.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.cardColor,
                    ),
                    child: ClipOval(
                      child: _buildAvatarImage(profile?.photoUrl, adSoyad, context),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  adSoyad.toUpperCase(),
                  style: AppFonts.barlowCondensed(
                    fontSize: 30,
                    color: context.textColor,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  eposta,
                  style: AppFonts.nunito(fontSize: 13, color: context.textColor38),
                ),
                const SizedBox(height: 16),
                if (profile?.isPremium == true)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.workspace_premium_rounded,
                          color: Color(0xFFFFD700),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'PRO ÜYE',
                          style: AppFonts.barlowCondensed(
                            color: const Color(0xFFFFD700),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (user != null)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PremiumPaywallScreen(uid: user.uid),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFFFFB300)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                            blurRadius: 12,
                            spreadRadius: 1,
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: Colors.black,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "PRO'YA YÜKSELT",
                            style: AppFonts.barlowCondensed(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                // Rütbe badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: renk.withValues(alpha: 0.1),
                        border: Border.all(color: renk.withValues(alpha: 0.4), width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            rutbe.toUpperCase(),
                            style: AppFonts.barlowCondensed(
                              fontSize: 22,
                              color: renk,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (profile?.previousSeasonRank != null && profile!.previousSeasonRank.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: context.textColor05,
                          border: Border.all(color: context.textColor12, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'GEÇEN SEZON',
                                  style: AppFonts.nunito(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: context.textColor38,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                Text(
                                  profile!.previousSeasonRank.toUpperCase(),
                                  style: AppFonts.barlowCondensed(
                                    fontSize: 13,
                                    color: RankService.getRankColor(profile!.previousSeasonRank),
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // ── SEZON İLERLEMESİ ──
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: context.cardColor,
                    border: Border.all(color: context.textColor10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            nextRank != null
                                ? 'SONRAKİ HEDEF: ${nextRank['name'].toUpperCase()}'
                                : 'ASTRA SEVİYESİNE ULAŞILDI!',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.textColor30,
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            nextRank != null
                                ? '${RankService.formatVolume(volumeToNext ?? 0)} kaldı'
                                : 'MAKSİMUM',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              color: renk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: context.textColor10,
                          valueColor: AlwaysStoppedAnimation<Color>(renk),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${RankService.formatVolume(currentVolume)} / ${nextRank != null ? RankService.formatVolume((nextRank['minVolume'] as int).toDouble()) : 'Sınırsız'}',
                            style: AppFonts.nunito(
                              fontSize: 12,
                              color: context.textColor54,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            RankService.getSeasonDisplayName(currentSeason),
                            style: AppFonts.nunito(
                              fontSize: 12,
                              color: context.textColor30,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: context.textColor10, height: 1),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 12, color: context.textColor30),
                              const SizedBox(width: 6),
                              Text(
                                'SEZON BİTİŞİ',
                                style: AppFonts.nunito(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor30,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            RankService.getSeasonEndDateString(),
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: context.textColor54,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── FİZİKSEL BİLGİLER ──
                Text(
                  'FİZİKSEL BİLGİLER',
                  style: AppFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.textColor30,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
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
                    const SizedBox(width: 12),
                    Expanded(
                      child: _profilBilgiKarti(
                        context,
                        'KİLO',
                        '${profile?.kilo.toInt() ?? 0} kg',
                        Icons.monitor_weight_outlined,
                        context.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _profilBilgiKarti(
                        context,
                        'SPOR GÜNÜ',
                        'Hf. ${profile?.sporGunu ?? 0}',
                        Icons.fitness_center_rounded,
                        const Color(0xFFFFD600),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // ── KİLO TAKİP GEÇMİŞİ ──
                if (user != null) ...[
                  Text(
                    'KİLO TAKİP GEÇMİŞİ',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: context.textColor30,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: DatabaseService().streamKiloGecmisi(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(strokeWidth: 2, color: context.secondaryColor),
                          ),
                        );
                      }
                      List<Map<String, dynamic>> gecmis = snapshot.data ?? [];
                      
                      final activeProfile = profile;
                      // Fallback: If history is empty, initialize with user's current/initial profile weight
                      if (gecmis.isEmpty && activeProfile != null && activeProfile.kilo > 0) {
                        gecmis = [
                          {
                            'kilo': activeProfile.kilo,
                            'tarih': activeProfile.joinedAt ?? DateTime.now(),
                          }
                        ];
                      }

                      if (gecmis.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: context.cardColor,
                            border: Border.all(color: context.textColor10),
                          ),
                          child: Center(
                            child: Text(
                              'Henüz kilo geçmişi kaydı bulunmuyor.',
                              style: AppFonts.nunito(color: context.textColor30, fontSize: 13),
                            ),
                          ),
                        );
                      }

                      final isPremium = profile?.isPremium ?? false;
                      if (!isPremium) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Tamamen bulanık grafik görüntüsü (hiç gözükmesin)
                            ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
                              child: Opacity(
                                opacity: 0.02,
                                child: IgnorePointer(
                                  child: KiloGrafigi(gecmis: gecmis),
                                ),
                              ),
                            ),
                            // Üstündeki kilit katmanı
                            Positioned.fill(
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => PremiumPaywallScreen(uid: user.uid),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.lock_rounded,
                                          color: Color(0xFFFFD700),
                                          size: 32,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'PRO ÜYELERE ÖZEL: KİLO ANALİZİ',
                                          style: AppFonts.barlowCondensed(
                                            color: const Color(0xFFFFD700),
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                        Text(
                                          'Grafiği açmak için dokunun',
                                          style: AppFonts.nunito(
                                            color: context.textColor30,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          ],
                        );
                      }

                      return KiloGrafigi(gecmis: gecmis);
                    },
                  ),
                  const SizedBox(height: 32),
                  _buildPrRecordsList(context, user.uid, adSoyad, rutbe, profile?.photoUrl),
                  const SizedBox(height: 32),
                ],

                SizedBox(height: MediaQuery.of(context).padding.bottom + 80),
              ],
            ),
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
          AppLogger.warn('ProfilTab', 'Avatar base64 decode hatası', e);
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
          fontSize: 44,
          color: context.textColor,
        ),
      ),
    );
  }

  Widget _profilBilgiKarti(BuildContext context, String baslik, String deger, IconData ikon, Color renk) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: context.cardColor,
        border: Border.all(color: renk.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(ikon, color: renk, size: 22),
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
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPrRecordsList(BuildContext context, String uid, String adSoyad, String rutbe, String? photoUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'KİŞİSEL REKORLAR (PR)',
          style: AppFonts.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: context.textColor30,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<ExerciseLog>>(
          stream: DatabaseService().streamAllExerciseLogs(uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: CircularProgressIndicator(strokeWidth: 2, color: context.secondaryColor),
                ),
              );
            }
            final logs = snapshot.data ?? [];
            if (logs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: context.cardColor,
                  border: Border.all(color: context.textColor10),
                ),
                child: Center(
                  child: Text(
                    'Henüz egzersiz kaydı bulunmuyor.',
                    style: AppFonts.nunito(color: context.textColor30, fontSize: 13),
                  ),
                ),
              );
            }

            // Calculate PRs: Map of exercise name -> max weight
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
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: context.cardColor,
                  border: Border.all(color: context.textColor10),
                ),
                child: Center(
                  child: Text(
                    'Henüz egzersiz kaydı bulunmuyor.',
                    style: AppFonts.nunito(color: context.textColor30, fontSize: 13),
                  ),
                ),
              );
            }

            // Convert to list of exercises with muscle groups
            final List<Map<String, dynamic>> prList = prMap.entries.map((entry) {
              final String exerciseName = entry.key;
              final double weight = entry.value;
              final String kasGrubu = ExerciseLibrary.getMuscleGroupForExercise(exerciseName);
              return {
                'exercise': exerciseName,
                'weight': weight,
                'kasGrubu': kasGrubu,
              };
            }).toList();

            // Define custom order of muscle groups for premium sorting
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
              'Diğer'
            ];

            // Sort by muscle group order, then by exercise name alphabetically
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
              return (a['exercise'] as String).compareTo(b['exercise'] as String);
            });

            return Container(
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.textColor10),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: prList.length,
                separatorBuilder: (context, index) => Divider(
                  color: context.textColor10,
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                itemBuilder: (context, index) {
                  final item = prList[index];
                  final String ex = item['exercise'];
                  final double weight = item['weight'];
                  final String kasGrubu = item['kasGrubu'];
                  final Color renk = _getKasGrubuColor(kasGrubu);
                  final IconData ikon = _getKasGrubuIcon(kasGrubu);

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        // Left: Muscle Group Icon with neon gradient/border
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: renk.withValues(alpha: 0.1),
                            border: Border.all(color: renk.withValues(alpha: 0.35), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: renk.withValues(alpha: 0.12),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: Icon(ikon, color: renk, size: 18),
                        ),
                        const SizedBox(width: 14),
                        
                        // Middle: Exercise name and muscle group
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
                              const SizedBox(height: 3),
                              Text(
                                kasGrubu.toUpperCase(),
                                style: AppFonts.nunito(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: context.textColor38,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Right: Weight value (neon styled)
                        Text(
                          '${weight.toStringAsFixed(1).replaceAll('.0', '')} KG',
                          style: AppFonts.barlowCondensed(
                            fontSize: 19,
                            color: renk,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Far Right: Share Button
                        IconButton(
                          icon: Icon(
                            Icons.share_rounded,
                            size: 18,
                            color: context.textColor38,
                          ),
                          tooltip: 'PR Paylaş',
                          onPressed: () {
                            final isPremium = profile?.isPremium ?? false;
                            if (!isPremium) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PremiumPaywallScreen(uid: uid),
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
      case 'Göğüs':   return const Color(0xFF42A5F5);
      case 'Sırt':    return const Color(0xFFAB47BC);
      case 'Bacak':   return const Color(0xFF66BB6A);
      case 'Omuz':    return const Color(0xFFFFCA28);
      case 'Biceps':  return const Color(0xFFFF7043);
      case 'Triceps': return const Color(0xFF5C6BC0);
      case 'Karın':   return const Color(0xFF26A69A);
      case 'Kardiyo': return const Color(0xFFEC407A);
      case 'Kalistenik': return const Color(0xFF78909C);
      default:        return const Color(0xFF42A5F5);
    }
  }

  IconData _getKasGrubuIcon(String kasGrubu) {
    switch (kasGrubu) {
      case 'Göğüs':   return Icons.fitness_center_rounded;
      case 'Sırt':    return Icons.sports_gymnastics_rounded;
      case 'Bacak':   return Icons.directions_walk_rounded;
      case 'Omuz':    return Icons.fitness_center_rounded;
      case 'Biceps':
      case 'Triceps': return Icons.bolt_rounded;
      case 'Karın':   return Icons.accessibility_new_rounded;
      case 'Kardiyo': return Icons.directions_run_rounded;
      case 'Kalistenik': return Icons.sports_gymnastics_rounded;
      default:        return Icons.fitness_center_rounded;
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
    return "$gun.$ay.$yil $saat:$dakika";
  }

  @override
  Widget build(BuildContext context) {
    if (gecmis.isEmpty) return const SizedBox.shrink();

    // Reverse to chronological order (oldest first)
    final kronolojikGecmis = gecmis.reversed.toList();
    final weights = kronolojikGecmis.map((e) => (e['kilo'] as num).toDouble()).toList();
    final dates = kronolojikGecmis.map((e) {
      final t = e['tarih'];
      if (t is String) return DateTime.tryParse(t) ?? DateTime.now();
      if (t is DateTime) return t;
      return DateTime.now();
    }).toList();

    // Calculate Trend
    String trendText = "Strateji Belirleniyor...";
    String degisimText = "";
    Color trendColor = context.textColor54;
    IconData trendIcon = Icons.linear_scale_rounded;

    if (weights.length >= 2) {
      final double sonKilo = weights.last;
      final double oncekiKilo = weights[weights.length - 2];
      final double fark = sonKilo - oncekiKilo;
      
      if (fark > 0) {
        trendText = "Hacim Artışı";
        degisimText = "+${fark.toStringAsFixed(1)} kg";
        trendColor = context.secondaryColor;
        trendIcon = Icons.trending_up_rounded;
      } else if (fark < 0) {
        trendText = "Definasyon";
        degisimText = "${fark.toStringAsFixed(1)} kg";
        trendColor = const Color(0xFFFF4081); // Neon Pembe/Mor (semantic define)
        trendIcon = Icons.trending_down_rounded;
      } else {
        trendText = "Stabil Seviye";
        degisimText = "0 kg";
        trendColor = context.textColor54;
        trendIcon = Icons.trending_flat_rounded;
      }
    }

    // Show at most 3 entries in the list to keep it compact
    final listItems = gecmis.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.textColor10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(trendIcon, color: trendColor, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    trendText.toUpperCase(),
                    style: AppFonts.barlowCondensed(
                      fontSize: 15,
                      color: trendColor,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              if (degisimText.isNotEmpty)
                Text(
                  degisimText,
                  style: AppFonts.barlowCondensed(
                    fontSize: 15,
                    color: trendColor,
                    letterSpacing: 1,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            width: double.infinity,
            child: CustomPaint(
              painter: KiloGrafikPainter(
                weights: weights,
                dates: dates,
                secondaryColor: context.secondaryColor,
                primaryColor: context.primaryColor,
                textColor: context.textColor,
                textColor24: context.textColor24,
                textColor10: context.textColor10,
              ),
            ),
          ),
          Divider(color: context.textColor10, height: 24),
          Text(
            'SON GÜNCELLEMELER',
            style: AppFonts.nunito(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: context.textColor24,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: listItems.length,
            separatorBuilder: (context, index) => Divider(color: context.textColor10, height: 1),
            itemBuilder: (context, index) {
              final veri = listItems[index];
              final kilo = (veri['kilo'] as num?)?.toDouble() ?? 0.0;
              final t = veri['tarih'];
              final DateTime? tarih = t is String ? DateTime.tryParse(t) : (t is DateTime ? t : null);
              final String tarihStr = tarih != null ? _formatTarih(tarih) : 'Bilinmeyen Tarih';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.scale_rounded, color: context.secondaryColor, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          '$kilo kg',
                          style: AppFonts.barlowCondensed(
                            fontSize: 16,
                            color: context.textColor,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      tarihStr,
                      style: AppFonts.nunito(
                        fontSize: 11,
                        color: context.textColor38,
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

    final double paddingX = 25.0;
    final double paddingY = 20.0;
    final double width = size.width;
    final double height = size.height;

    double maxWeight = weights.reduce((a, b) => a > b ? a : b);
    double minWeight = weights.reduce((a, b) => a < b ? a : b);

    // If all weights are same, pad min/max
    if (maxWeight == minWeight) {
      maxWeight += 5;
      minWeight -= 5;
    } else {
      // Add 20% padding to top and bottom of Y axis for readability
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
      final double y = height - paddingY - (weights[i] - minWeight) * (height - 2 * paddingY) / (maxWeight - minWeight);
      points.add(Offset(x, y));
    }

    // Draw grid lines
    final Paint gridPaint = Paint()
      ..color = textColor10
      ..strokeWidth = 1.0;
    
    // Draw 3 horizontal lines (min, middle, max)
    for (int i = 0; i < 3; i++) {
      final double y = paddingY + i * (height - 2 * paddingY) / 2;
      canvas.drawLine(Offset(paddingX, y), Offset(width - paddingX, y), gridPaint);
    }

    // Build the smooth curved path
    final Path path = Path();
    final Path fillPath = Path();

    if (points.length >= 2) {
      path.moveTo(points.first.dx, points.first.dy);
      fillPath.moveTo(points.first.dx, height - paddingY);
      fillPath.lineTo(points.first.dx, points.first.dy);

      for (int i = 0; i < points.length - 1; i++) {
        final p1 = points[i];
        final p2 = points[i + 1];
        // Control points located midway horizontally (smooth Bezier curve)
        final controlPoint1 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p1.dy);
        final controlPoint2 = Offset(p1.dx + (p2.dx - p1.dx) / 2, p2.dy);
        
        path.cubicTo(
          controlPoint1.dx, controlPoint1.dy,
          controlPoint2.dx, controlPoint2.dy,
          p2.dx, p2.dy,
        );
        fillPath.cubicTo(
          controlPoint1.dx, controlPoint1.dy,
          controlPoint2.dx, controlPoint2.dy,
          p2.dx, p2.dy,
        );
      }
      fillPath.lineTo(points.last.dx, height - paddingY);
      fillPath.close();
    } else if (points.length == 1) {
      // Draw a short flat line if there's only 1 point
      final p = points.first;
      path.moveTo(p.dx - 20, p.dy);
      path.lineTo(p.dx + 20, p.dy);
    }

    // Draw gradient fill under the curved line
    if (points.length >= 2) {
      final Paint fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            secondaryColor.withValues(alpha: 0.18),
            primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTRB(0, paddingY, 0, height - paddingY))
        ..style = PaintingStyle.fill;

      canvas.drawPath(fillPath, fillPaint);
    }

    // Draw the main line
    final Paint linePaint = Paint()
      ..color = secondaryColor
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Glowing shadow for the line
    final Paint glowPaint = Paint()
      ..color = secondaryColor.withValues(alpha: 0.3)
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, linePaint);

    // Draw points & values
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
      
      // Draw outer circle
      canvas.drawCircle(p, 5.0, outerDotPaint);
      // Draw inner circle
      canvas.drawCircle(p, 2.5, innerDotPaint);

      // Draw weight value above dot
      textPainter.text = TextSpan(
        text: "${weights[i].toStringAsFixed(1)} kg",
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

      // Draw date below dot
      final String dateStr = "${dates[i].day}.${dates[i].month}";
      textPainter.text = TextSpan(
        text: dateStr,
        style: AppFonts.nunito(
          color: textColor24,
          fontSize: 8,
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
  bool shouldRepaint(covariant KiloGrafikPainter oldDelegate) => true;
}
