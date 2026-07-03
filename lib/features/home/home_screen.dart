import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import '../../core/services/auth_service.dart';
import '../../core/security/auth_guard.dart';
import '../../core/services/database_service.dart';
import '../../core/models/user_profile.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/rest_timer_manager.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/screen_logger.dart';
import 'tabs/ana_sayfa_tab.dart';
import 'tabs/hareketler_tab.dart';
import 'tabs/siralama_tab.dart';
import 'tabs/profil_tab.dart';
import 'widgets/egzersiz_log_modal.dart';

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> with SingleTickerProviderStateMixin, ScreenLogger {
  @override
  String get screenTag => 'AnaEkran';

  int _secilenIndex = 0;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _sekmeDegistir(int index) {
    if (index == _secilenIndex) return;
    const tabAdlari = ['AnaSayfa', 'Hareketler', 'Siralama', 'Profil'];
    AppLogger.action('AnaEkran', 'Sekme değişti: ${tabAdlari[index]}');
    setState(() => _secilenIndex = index);
    _animController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return AuthGuard(
      child: _buildHome(context),
    );
  }

  Widget _buildHome(BuildContext context) {
    final user = AuthService().currentUser!;

    return StreamBuilder<UserProfile?>(
      stream: DatabaseService().streamUserProfile(user.uid),
      builder: (context, snapshot) {
        final profile = snapshot.data;

        final sayfalar = [
          AnaSayfaTab(profile: profile),
          HareketlerTab(profile: profile),
          SiralamaTab(profile: profile),
          ProfilTab(profile: profile),
        ];

        return Scaffold(
          backgroundColor: context.scaffoldBackgroundColor,
          extendBody: true,
          body: Stack(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: KeyedSubtree(
                  key: ValueKey(_secilenIndex),
                  child: sayfalar[_secilenIndex],
                ),
              ),
              Positioned(
                bottom: 80 + MediaQuery.of(context).padding.bottom,
                left: 16,
                right: 16,
                child: _buildFloatingRestTimer(context, user.uid),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  Widget _buildFloatingRestTimer(BuildContext context, String uid) {
    return ListenableBuilder(
      listenable: RestTimerManager(),
      builder: (context, child) {
        final timer = RestTimerManager();
        if (!timer.isActive) return const SizedBox.shrink();

        final mins = timer.remainingSeconds ~/ 60;
        final secs = timer.remainingSeconds % 60;
        const themeColor = Color(0xFF26A69A);

        return GestureDetector(
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                child: EgzersizLogModal(
                  hareketAdi: timer.exerciseName,
                  kasGrubu: timer.kasGrubu,
                  uid: uid,
                ),
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: themeColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: themeColor.withValues(alpha: 0.1),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.65),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: themeColor.withValues(alpha: 0.15),
                        ),
                        child: const Icon(
                          Icons.timer_rounded,
                          color: themeColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DİNLENME SÜRESİ',
                              style: AppFonts.nunito(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: themeColor,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              timer.exerciseName.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.barlowCondensed(
                                fontSize: 16,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '$mins:${secs.toString().padLeft(2, '0')}',
                        style: AppFonts.barlowCondensed(
                          fontSize: 22,
                          color: timer.remainingSeconds <= 10
                              ? Colors.redAccent
                              : themeColor,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => timer.stopTimer(),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white38,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav() {
    const sekmeIkonlar = [
      Icons.home_rounded,
      Icons.fitness_center_rounded,
      Icons.leaderboard_rounded,
      Icons.person_rounded,
    ];
    const sekmeYazilar = ['Ana Sayfa', 'Hareketler', 'Sıralama', 'Profil'];

    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        border: Border(
          top: BorderSide(
            color: context.textColor10,
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDarkMode ? 0.6 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom,
        ),
        child: Row(
          children: List.generate(4, (i) {
            final secili = _secilenIndex == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => _sekmeDegistir(i),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  height: 60,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: secili
                              ? context.secondaryColor.withValues(alpha: 0.15)
                              : Colors.transparent,
                        ),
                        child: Icon(
                          sekmeIkonlar[i],
                          size: 20,
                          color: secili
                              ? context.secondaryColor
                              : context.textColor30,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sekmeYazilar[i],
                        style: AppFonts.nunito(
                          fontSize: 9,
                          fontWeight: secili ? FontWeight.w700 : FontWeight.w400,
                          color: secili
                              ? context.secondaryColor
                              : context.textColor30,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
