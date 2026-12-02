import 'dart:ui';

import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/models/user_profile.dart';
import 'package:astralift/core/security/auth_guard.dart';
import 'package:astralift/core/services/auth_service.dart';
import 'package:astralift/core/services/database_service.dart';
import 'package:astralift/core/services/rest_timer_manager.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/utils/app_logger.dart';
import 'package:astralift/core/utils/screen_logger.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tabs/ana_sayfa_tab.dart';
import 'tabs/hareketler_tab.dart';
import 'tabs/profil_tab.dart';
import 'tabs/siralama_tab.dart';
import 'widgets/egzersiz_log_modal.dart';

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key});

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> with ScreenLogger {
  @override
  String get screenTag => 'AnaEkran';

  int _secilenIndex = 0;
  String? _uid;
  Stream<UserProfile?>? _profileStream;

  @override
  void initState() {
    super.initState();
    _initProfileStream();
  }

  void _initProfileStream() {
    final uid = AuthService().currentUser?.uid;
    _uid = uid;
    _profileStream =
        uid != null ? DatabaseService().streamUserProfile(uid) : null;
  }

  void _sekmeDegistir(int index) {
    if (index == _secilenIndex) return;
    const tabAdlari = ['AnaSayfa', 'Hareketler', 'Siralama', 'Profil'];
    AppLogger.action('AnaEkran', 'Sekme değişti: ${tabAdlari[index]}');
    HapticFeedback.selectionClick();
    setState(() => _secilenIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: context.cardColor,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: AuthGuard(
        child: _buildHome(context),
      ),
    );
  }

  Widget _buildHome(BuildContext context) {
    final uid = _uid ?? AuthService().currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        backgroundColor: context.scaffoldBackgroundColor,
        body: AppEmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Oturum bulunamadı',
          subtitle: 'Devam etmek için lütfen tekrar giriş yapın.',
          actionLabel: 'Yenile',
          onAction: () => setState(_initProfileStream),
        ),
      );
    }

    if (_profileStream == null || _uid != uid) {
      _uid = uid;
      _profileStream = DatabaseService().streamUserProfile(uid);
    }

    return StreamBuilder<UserProfile?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        final error = snapshot.error;
        if (snapshot.hasError && !snapshot.hasData && error != null) {
          final failure = AppFailure.fromException(error);
          return Scaffold(
            backgroundColor: context.scaffoldBackgroundColor,
            body: AppErrorState(
              title: 'Profil yüklenemedi',
              message: failure.message,
              onRetry: () {
                setState(() {
                  _profileStream = DatabaseService().streamUserProfile(uid);
                });
              },
            ),
          );
        }

        final profile = snapshot.data;

        return Scaffold(
          backgroundColor: context.scaffoldBackgroundColor,
          extendBody: true,
          body: Stack(
            children: [
              IndexedStack(
                index: _secilenIndex,
                children: [
                  AnaSayfaTab(profile: profile),
                  HareketlerTab(profile: profile),
                  SiralamaTab(profile: profile),
                  ProfilTab(profile: profile),
                ],
              ),
              Positioned(
                bottom: 76 + MediaQuery.of(context).padding.bottom,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                child: _buildFloatingRestTimer(context, uid),
              ),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(context),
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
        final accentColor = timer.remainingSeconds <= 10
            ? context.dangerColor
            : context.successColor;

        return GestureDetector(
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: EgzersizLogModal(
                  hareketAdi: timer.exerciseName,
                  kasGrubu: timer.kasGrubu,
                  uid: uid,
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: AppRadius.lgBorder,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: context.cardColor.withValues(
                    alpha: context.isDarkMode ? 0.88 : 0.94,
                  ),
                  borderRadius: AppRadius.lgBorder,
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.4),
                    width: AppColors.hairlineBorderWidth,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentColor.withValues(alpha: 0.14),
                      ),
                      child: Icon(
                        Icons.timer_rounded,
                        color: accentColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DİNLENME SÜRESİ',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.nunito(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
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
                              color: context.textColor,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '$mins:${secs.toString().padLeft(2, '0')}',
                      style: AppFonts.barlowCondensed(
                        fontSize: 22,
                        color: accentColor,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    InkWell(
                      onTap: () => timer.stopTimer(),
                      borderRadius: AppRadius.smBorder,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        child: Icon(
                          Icons.close_rounded,
                          color: context.mutedTextColor,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    const sekmeIkonlar = [
      Icons.home_outlined,
      Icons.fitness_center_outlined,
      Icons.leaderboard_outlined,
      Icons.person_outline_rounded,
    ];
    const sekmeAktifIkonlar = [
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
            color: context.surfaceBorderColor,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(4, (i) {
              final secili = _secilenIndex == i;
              final activeColor = context.primaryColor;
              final inactiveColor = context.mutedTextColor;

              return Expanded(
                child: InkWell(
                  onTap: () => _sekmeDegistir(i),
                  splashColor: activeColor.withValues(alpha: 0.08),
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: AppDurations.fast,
                        curve: AppDurations.standardCurve,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.pillBorder,
                          color: secili
                              ? activeColor.withValues(alpha: 0.12)
                              : Colors.transparent,
                        ),
                        child: Icon(
                          secili ? sekmeAktifIkonlar[i] : sekmeIkonlar[i],
                          size: 21,
                          color: secili ? activeColor : inactiveColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sekmeYazilar[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.nunito(
                          fontSize: 10,
                          fontWeight: secili ? FontWeight.w700 : FontWeight.w500,
                          color: secili ? context.textColor : inactiveColor,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
