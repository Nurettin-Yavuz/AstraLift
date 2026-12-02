import 'package:astralift/core/constants/exercise_library.dart';
import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/models/exercise_log.dart';
import 'package:astralift/core/models/user_profile.dart';
import 'package:astralift/core/services/auth_service.dart';
import 'package:astralift/core/services/database_service.dart';
import 'package:astralift/core/theme/app_fonts.dart';
import 'package:astralift/core/theme/app_theme.dart';
import 'package:astralift/core/theme/app_tokens.dart';
import 'package:astralift/core/widgets/app_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/egzersiz_log_modal.dart';
import '../widgets/exercise_icon.dart';

class HareketlerTab extends StatefulWidget {
  final UserProfile? profile;
  const HareketlerTab({super.key, this.profile});

  @override
  State<HareketlerTab> createState() => _HareketlerTabState();
}

class _HareketlerTabState extends State<HareketlerTab> {
  late String _secilenGun;
  String _searchQuery = '';
  String _secilenKasGrubu = 'Program';
  final TextEditingController _searchController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();

  String _activeUid = '';
  Stream<List<ExerciseLog>>? _todayLogsStream;

  String get _uid =>
      widget.profile?.uid ?? AuthService().currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _secilenGun = ExerciseLibrary.bugunAdi();
    _syncStream(force: true);
  }

  @override
  void didUpdateWidget(covariant HareketlerTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_uid != _activeUid) {
      _syncStream(force: true);
    }
  }

  void _syncStream({bool force = false}) {
    final uid = _uid;
    if (!force && uid == _activeUid) return;
    _activeUid = uid;
    _todayLogsStream = uid.isNotEmpty
        ? _dbService.streamDailyExerciseLogs(uid, DateTime.now())
        : null;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _gunKaslari(String gun) {
    final profile = widget.profile;
    if (profile == null) return [];
    return profile.antrenmanProgrami[gun] ?? [];
  }

  bool _isHareketSecili(String ad) {
    final profile = widget.profile;
    if (profile == null) return true;
    return profile.seciliHareketler.contains(ad);
  }

  Future<void> _toggleSecim(String ad) async {
    final profile = widget.profile;
    if (profile == null) return;
    HapticFeedback.selectionClick();
    try {
      await _dbService.toggleExerciseSelection(
        _uid,
        ad,
        profile.seciliHareketler,
      );
    } catch (e) {
      if (!mounted) return;
      final failure = AppFailure.fromException(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: context.dangerColor,
        ),
      );
    }
  }

  List<Map<String, dynamic>> _getFilteredExercises() {
    return ExerciseLibrary.filterExercises(
      searchQuery: _searchQuery,
      secilenKasGrubu: _secilenKasGrubu,
      secilenGun: _secilenGun,
      gunKaslari: _gunKaslari(_secilenGun),
      isHareketSecili: _isHareketSecili,
    );
  }

  void _kiloGir(String hareket, String kasGrubu) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: EgzersizLogModal(
          hareketAdi: hareket,
          kasGrubu: kasGrubu,
          uid: _uid,
        ),
      ),
    );
  }

  Widget _kasChip(String kas) {
    final secili = _secilenKasGrubu == kas;
    final primaryRenk = context.primaryColor;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _secilenKasGrubu = kas);
      },
      child: AnimatedContainer(
        duration: AppDurations.fast,
        curve: AppDurations.standardCurve,
        margin: const EdgeInsets.only(right: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: AppRadius.mdBorder,
          color: secili ? primaryRenk : context.surfaceElevatedColor,
          border: Border.all(
            color: secili ? primaryRenk : context.surfaceBorderColor,
            width: AppColors.hairlineBorderWidth,
          ),
        ),
        child: Center(
          child: Text(
            kas.toUpperCase(),
            style: AppFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: secili ? context.onPrimaryColor : context.textColor,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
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
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  MediaQuery.of(context).padding.top + AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HAREKETLER',
                      style: AppFonts.barlowCondensed(
                        fontSize: 30,
                        color: context.textColor,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _searchController,
                      hint: 'Egzersiz ara...',
                      fillColor: context.surfaceElevatedColor,
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: context.mutedTextColor,
                        size: 20,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                color: context.mutedTextColor,
                                size: 18,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ],
                ),
              ),
              if (_searchQuery.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: SizedBox(
                    height: 36,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenHorizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: ExerciseLibrary.kasFiltreleri.length,
                      itemBuilder: (_, i) =>
                          _kasChip(ExerciseLibrary.kasFiltreleri[i]),
                    ),
                  ),
                ),
              if (_searchQuery.isEmpty && _secilenKasGrubu == 'Program')
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: SizedBox(
                    height: 40,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: AppSpacing.screenHorizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: ExerciseLibrary.gunler.length,
                      itemBuilder: (_, i) {
                        final gun = ExerciseLibrary.gunler[i];
                        final secili = gun == _secilenGun;
                        final buGundeKasVar = _gunKaslari(gun).isNotEmpty;
                        final secRenk = context.secondaryColor;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _secilenGun = gun);
                          },
                          child: AnimatedContainer(
                            duration: AppDurations.fast,
                            curve: AppDurations.standardCurve,
                            margin: const EdgeInsets.only(right: AppSpacing.sm),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.mdBorder,
                              color: secili
                                  ? secRenk
                                  : (buGundeKasVar
                                      ? secRenk.withValues(alpha: 0.1)
                                      : Colors.transparent),
                              border: Border.all(
                                color: secili
                                    ? secRenk
                                    : (buGundeKasVar
                                        ? secRenk.withValues(alpha: 0.35)
                                        : context.surfaceBorderColor),
                                width: AppColors.hairlineBorderWidth,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                gun.substring(0, 3).toUpperCase(),
                                style: AppFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: secili
                                      ? Colors.white
                                      : (buGundeKasVar
                                          ? secRenk
                                          : context.mutedTextColor),
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _todayLogsStream == null
              ? const AppEmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'Oturum bulunamadı',
                  subtitle: 'Hareketleri görmek için lütfen giriş yapın.',
                )
              : StreamBuilder<List<ExerciseLog>>(
                  stream: _todayLogsStream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const AppLoadingView();
                    }

                    final error = snapshot.error;
                    if (snapshot.hasError && error != null) {
                      final failure = AppFailure.fromException(error);
                      return AppErrorState(
                        title: 'Hareket verileri alınamadı',
                        message: failure.message,
                        onRetry: () => setState(() => _syncStream(force: true)),
                      );
                    }

                    final loggedMap = <String, ExerciseLog>{};
                    final logs = snapshot.data ?? const <ExerciseLog>[];
                    for (final log in logs) {
                      loggedMap[log.hareketAdi] = log;
                    }

                    final hareketListesi = _getFilteredExercises();

                    if (hareketListesi.isEmpty) {
                      final programdaAktifYok = _secilenKasGrubu == 'Program' &&
                          _searchQuery.isEmpty &&
                          _gunKaslari(_secilenGun).isNotEmpty;

                      return AppEmptyState(
                        icon: _searchQuery.isNotEmpty
                            ? Icons.search_off_rounded
                            : (programdaAktifYok
                                ? Icons.star_outline_rounded
                                : Icons.hotel_rounded),
                        title: _searchQuery.isNotEmpty
                            ? 'Egzersiz bulunamadı'
                            : (programdaAktifYok
                                ? 'Hareket seçilmedi'
                                : 'Dinlenme günü'),
                        subtitle: _searchQuery.isNotEmpty
                            ? 'Farklı bir anahtar kelime ile tekrar deneyin.'
                            : (programdaAktifYok
                                ? 'Bu günün kas grupları için kütüphaneden yıldız ikonuna dokunarak hareket ekleyin.'
                                : 'Kaslar dinlenirken gelişir.'),
                      );
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.lg,
                        AppSpacing.lg,
                        MediaQuery.of(context).padding.bottom + 96,
                      ),
                      itemCount: hareketListesi.length,
                      itemBuilder: (context, index) {
                        final hareket = hareketListesi[index];
                        final kas = hareket['kas'] as String;
                        final ad = hareket['ad'] as String;
                        final oncekiKas = index > 0
                            ? hareketListesi[index - 1]['kas'] as String
                            : null;
                        final showHeader = kas != oncekiKas;
                        final log = loggedMap[ad];
                        final starred = _isHareketSecili(ad);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showHeader) ...[
                              if (index > 0)
                                const SizedBox(height: AppSpacing.md),
                              AppSectionHeader(
                                title: kas,
                                isUppercase: true,
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                  top: AppSpacing.xs,
                                ),
                              ),
                            ],
                            AppCard(
                              margin: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.md,
                              ),
                              backgroundColor: log != null
                                  ? context.secondaryColor
                                      .withValues(alpha: 0.08)
                                  : context.cardColor,
                              borderColor: log != null
                                  ? context.secondaryColor
                                      .withValues(alpha: 0.35)
                                  : context.surfaceBorderColor,
                              onTap: () => _kiloGir(ad, kas),
                              child: Row(
                                children: [
                                  ExerciseIcon(kasGrubu: kas),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ad,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppFonts.nunito(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: context.textColor,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          log != null
                                              ? '${log.setler.length} Set Kaydedildi'
                                              : 'Set girmek için dokun',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppFonts.nunito(
                                            fontSize: 12,
                                            color: log != null
                                                ? context.secondaryColor
                                                : context.mutedTextColor,
                                            fontWeight: log != null
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (log != null) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: context.secondaryColor,
                                      size: 20,
                                    ),
                                  ],
                                  const SizedBox(width: AppSpacing.sm),
                                  InkWell(
                                    onTap: () => _toggleSecim(ad),
                                    borderRadius: AppRadius.smBorder,
                                    child: Padding(
                                      padding: const EdgeInsets.all(
                                        AppSpacing.xs,
                                      ),
                                      child: Icon(
                                        starred
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        color: starred
                                            ? context.warningColor
                                            : context.mutedTextColor,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
