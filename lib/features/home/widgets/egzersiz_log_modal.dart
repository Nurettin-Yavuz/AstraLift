import 'package:astralift/core/errors/result.dart';
import 'package:astralift/core/models/exercise_log.dart';
import 'package:astralift/core/security/input_validator.dart';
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

import 'exercise_icon.dart';
import 'pr_kutlama_diyalogu.dart';

class EgzersizLogModal extends StatefulWidget {
  final String hareketAdi;
  final String kasGrubu;
  final String uid;

  const EgzersizLogModal({
    super.key,
    required this.hareketAdi,
    required this.kasGrubu,
    required this.uid,
  });

  @override
  State<EgzersizLogModal> createState() => EgzersizLogModalState();
}

class EgzersizLogModalState extends State<EgzersizLogModal> with ScreenLogger {
  @override
  String get screenTag => 'EgzersizLog';

  final List<Map<String, TextEditingController>> _setControllers = [];
  final List<bool> _setCompleted = [];
  final DatabaseService _dbService = DatabaseService();
  late final Stream<ExerciseLog?> _lastLogStream;
  bool _isLoading = false;

  int _selectedRestDuration = 90;

  @override
  void initState() {
    super.initState();
    _lastLogStream =
        _dbService.streamLastExerciseLog(widget.uid, widget.hareketAdi);
    _loadTodayLog();
  }

  void _disposeControllers() {
    for (final ctrMap in _setControllers) {
      ctrMap['kilo']?.dispose();
      ctrMap['tekrar']?.dispose();
    }
    _setControllers.clear();
    _setCompleted.clear();
  }

  Future<void> _loadTodayLog() async {
    AppLogger.action(
      'EgzersizLog',
      'Bugünkü log yükleniyor: ${widget.hareketAdi}',
    );
    setState(() => _isLoading = true);
    try {
      final log =
          await _dbService.getTodayExerciseLog(widget.uid, widget.hareketAdi);
      if (!mounted) return;
      _disposeControllers();
      if (log != null && log.setler.isNotEmpty) {
        for (final s in log.setler) {
          _ekleSet(
            defKilo: s.kilo > 0
                ? s.kilo.toString().replaceAll(RegExp(r'\.0$'), '')
                : '',
            defTekrar: s.tekrar > 0 ? s.tekrar.toString() : '',
            isCompleted: true,
          );
        }
      } else {
        _ekleSet(defKilo: '', defTekrar: '', isCompleted: false);
        _ekleSet(defKilo: '', defTekrar: '', isCompleted: false);
        _ekleSet(defKilo: '', defTekrar: '', isCompleted: false);
      }
    } catch (e, st) {
      AppLogger.error('EgzersizLog', 'Log yükleme hatası', e, st);
      if (!mounted) return;
      final failure = AppFailure.fromException(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: context.dangerColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _ekleSet({
    required String defKilo,
    required String defTekrar,
    bool isCompleted = false,
  }) {
    _setControllers.add({
      'kilo': TextEditingController(text: defKilo),
      'tekrar': TextEditingController(text: defTekrar),
    });
    _setCompleted.add(isCompleted);
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _toggleSetCompletion(int index) {
    final currentlyCompleted = _setCompleted[index];
    setState(() {
      _setCompleted[index] = !currentlyCompleted;
    });

    if (!currentlyCompleted) {
      HapticFeedback.lightImpact();
      RestTimerManager().startTimer(
        widget.hareketAdi,
        widget.kasGrubu,
        _selectedRestDuration,
      );
    } else {
      if (RestTimerManager().isActive &&
          RestTimerManager().exerciseName == widget.hareketAdi) {
        RestTimerManager().stopTimer();
      }
    }
  }

  Future<void> _kaydet() async {
    final List<WorkoutSet> setler = [];
    double maxKiloThisSession = 0;
    for (int i = 0; i < _setControllers.length; i++) {
      final ctrMap = _setControllers[i];
      final kiloStr = ctrMap['kilo']?.text.trim() ?? '';
      final tekrarStr = ctrMap['tekrar']?.text.trim() ?? '';

      final rawKilo = double.tryParse(kiloStr) ?? 0.0;
      final rawTekrar = int.tryParse(tekrarStr) ?? 0;
      if (rawKilo <= 0 && rawTekrar <= 0) continue;

      final kilo = InputValidator.clampWeight(rawKilo);
      final tekrar = InputValidator.clampReps(rawTekrar);
      if (kilo > maxKiloThisSession) maxKiloThisSession = kilo;

      setler.add(
        WorkoutSet(
          setNo: setler.length + 1,
          kilo: kilo,
          tekrar: tekrar,
        ),
      );
    }

    if (setler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('En az bir geçerli set girin.'),
          backgroundColor: context.dangerColor,
        ),
      );
      return;
    }

    AppLogger.action(
      'EgzersizLog',
      'Kaydediliyor: ${widget.hareketAdi} (${setler.length} set)',
    );
    setState(() => _isLoading = true);
    try {
      final validationError = await _dbService.validateRealisticWeights(
        widget.uid,
        widget.hareketAdi,
        setler,
      );
      if (!mounted) return;
      if (validationError != null) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validationError),
            backgroundColor: context.dangerColor,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }

      final prKilo = await _dbService.checkForPR(
        widget.uid,
        widget.hareketAdi,
        maxKiloThisSession,
      );
      if (!mounted) return;

      await _dbService.saveExerciseLog(widget.uid, widget.hareketAdi, setler);
      if (!mounted) return;

      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      final successColor = context.successColor;
      final rootContext = navigator.context;

      navigator.pop();

      if (prKilo != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (rootContext.mounted) {
            showDialog(
              context: rootContext,
              builder: (ctx) => PrKutlamaDiyalogu(
                hareketAdi: widget.hareketAdi,
                prKilo: prKilo,
              ),
            );
          }
        });
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text('${widget.hareketAdi} başarıyla kaydedildi.'),
            backgroundColor: successColor,
          ),
        );
      }
    } catch (e, st) {
      AppLogger.error('EgzersizLog', 'Kaydetme hatası', e, st);
      if (!mounted) return;
      final failure = AppFailure.fromException(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(failure.message),
          backgroundColor: context.dangerColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final successColor = context.successColor;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        MediaQuery.of(context).padding.bottom + AppSpacing.xl,
      ),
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.pillBorder,
                  color: context.mutedTextColor.withValues(alpha: 0.35),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                ExerciseIcon(kasGrubu: widget.kasGrubu, size: 42),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.hareketAdi.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.barlowCondensed(
                          fontSize: 24,
                          color: context.textColor,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        widget.kasGrubu,
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: context.mutedTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            StreamBuilder<ExerciseLog?>(
              stream: _lastLogStream,
              builder: (context, snapshot) {
                final lastLog = snapshot.data;
                if (lastLog == null) return const SizedBox.shrink();

                final dateStr =
                    "${lastLog.tarih.day.toString().padLeft(2, '0')}.${lastLog.tarih.month.toString().padLeft(2, '0')}.${lastLog.tarih.year}";
                final setDetailList = lastLog.setler
                    .map(
                      (s) =>
                          "S${s.setNo}: ${s.kilo.toString().replaceAll(RegExp(r'\.0$'), '')}kg x ${s.tekrar}",
                    )
                    .join(' · ');

                return AppCard(
                  margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  backgroundColor:
                      context.secondaryColor.withValues(alpha: 0.07),
                  borderColor: context.secondaryColor.withValues(alpha: 0.25),
                  radius: AppRadius.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            color: context.secondaryColor,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'SON ANTRENMAN ($dateStr)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: context.secondaryColor,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        setDetailList,
                        style: AppFonts.nunito(
                          fontSize: 12,
                          color: context.textColor70,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (_isLoading)
              const AppLoadingView(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              )
            else
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 32,
                          child: Text(
                            'SET',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.mutedTextColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(
                          child: Text(
                            'KİLO (KG)',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.mutedTextColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(
                          child: Text(
                            'TEKRAR',
                            style: AppFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: context.mutedTextColor,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 68),
                      ],
                    ),
                  ),
                  Divider(color: context.dividerColor, height: 1),
                  const SizedBox(height: AppSpacing.sm),
                  ...List.generate(_setControllers.length, (index) {
                    final kiloCtr = _setControllers[index]['kilo'];
                    final tekrarCtr = _setControllers[index]['tekrar'];
                    if (kiloCtr == null || tekrarCtr == null) {
                      return const SizedBox.shrink();
                    }
                    final completed = _setCompleted[index];
                    final rowAccent =
                        completed ? successColor : context.primaryColor;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 32,
                            child: Center(
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: rowAccent.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: rowAccent.withValues(alpha: 0.4),
                                    width: AppColors.hairlineBorderWidth,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: AppFonts.barlowCondensed(
                                      fontSize: 13,
                                      color: rowAccent,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            child: _buildNumericInput(
                              controller: kiloCtr,
                              completed: completed,
                              decimal: true,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            child: _buildNumericInput(
                              controller: tekrarCtr,
                              completed: completed,
                              decimal: false,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          SizedBox(
                            width: 34,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                completed
                                    ? Icons.check_circle_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: completed
                                    ? successColor
                                    : context.mutedTextColor,
                                size: 22,
                              ),
                              onPressed: () => _toggleSetCompletion(index),
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.remove_circle_outline_rounded,
                                color: context.dangerColor,
                                size: 20,
                              ),
                              onPressed: () {
                                if (_setControllers.length > 1) {
                                  setState(() {
                                    kiloCtr.dispose();
                                    tekrarCtr.dispose();
                                    _setControllers.removeAt(index);
                                    _setCompleted.removeAt(index);
                                  });
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'En az 1 set bulunmalıdır.',
                                      ),
                                      backgroundColor: context.dangerColor,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.lg),
                  ListenableBuilder(
                    listenable: RestTimerManager(),
                    builder: (context, child) {
                      final timer = RestTimerManager();
                      final isThisExerciseTimer = timer.isActive &&
                          timer.exerciseName == widget.hareketAdi;
                      return Column(
                        children: [
                          _buildRestTimerButtons(),
                          if (isThisExerciseTimer) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _buildRestTimer(timer),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Set Ekle',
                          icon: Icons.add_rounded,
                          variant: AppButtonVariant.secondary,
                          isFullWidth: true,
                          onPressed: () {
                            setState(() {
                              _ekleSet(
                                defKilo: '',
                                defTekrar: '',
                                isCompleted: false,
                              );
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppButton(
                          label: 'Kaydet',
                          icon: Icons.check_rounded,
                          variant: AppButtonVariant.primary,
                          isFullWidth: true,
                          isLoading: _isLoading,
                          onPressed: _isLoading ? null : _kaydet,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNumericInput({
    required TextEditingController controller,
    required bool completed,
    required bool decimal,
  }) {
    final successColor = context.successColor;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: completed
            ? successColor.withValues(alpha: 0.08)
            : context.surfaceElevatedColor,
        borderRadius: AppRadius.mdBorder,
        border: Border.all(
          color: completed
              ? successColor.withValues(alpha: 0.4)
              : context.surfaceBorderColor,
          width: AppColors.hairlineBorderWidth,
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: decimal
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.number,
        inputFormatters: [
          decimal
              ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
              : FilteringTextInputFormatter.digitsOnly,
        ],
        textAlign: TextAlign.center,
        style: AppFonts.barlowCondensed(
          fontSize: 18,
          color: context.textColor,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          hintText: '0',
          hintStyle: TextStyle(color: context.mutedTextColor),
        ),
      ),
    );
  }

  String _formatDuration(int sn) {
    if (sn == 90) return '1.5dk';
    if (sn >= 60) {
      final mins = sn ~/ 60;
      final secs = sn % 60;
      final secsStr = secs > 0 ? '${secs}sn' : '';
      return '${mins}dk$secsStr';
    }
    return '${sn}sn';
  }

  Widget _buildRestTimerButtons() {
    final successColor = context.successColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.timer_outlined,
              color: context.mutedTextColor,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              'DİNLENME SÜRESİ',
              style: AppFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: context.mutedTextColor,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [30, 60, 90, 120, 180].map((sn) {
                    final isSelected = _selectedRestDuration == sn;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedRestDuration = sn);
                        if (RestTimerManager().isActive &&
                            RestTimerManager().exerciseName ==
                                widget.hareketAdi) {
                          RestTimerManager().startTimer(
                            widget.hareketAdi,
                            widget.kasGrubu,
                            sn,
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.smBorder,
                          color: isSelected
                              ? successColor.withValues(alpha: 0.14)
                              : context.surfaceElevatedColor,
                          border: Border.all(
                            color: isSelected
                                ? successColor
                                : context.surfaceBorderColor,
                            width: AppColors.hairlineBorderWidth,
                          ),
                        ),
                        child: Text(
                          _formatDuration(sn),
                          style: AppFonts.nunito(
                            fontSize: 11,
                            color: isSelected
                                ? successColor
                                : context.mutedTextColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Material(
              color: successColor,
              borderRadius: AppRadius.smBorder,
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  RestTimerManager().startTimer(
                    widget.hareketAdi,
                    widget.kasGrubu,
                    _selectedRestDuration,
                  );
                },
                borderRadius: AppRadius.smBorder,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'BAŞLAT',
                        style: AppFonts.barlowCondensed(
                          fontSize: 12,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRestTimer(RestTimerManager timer) {
    final progress =
        timer.totalSeconds > 0 ? timer.remainingSeconds / timer.totalSeconds : 0.0;
    final mins = timer.remainingSeconds ~/ 60;
    final secs = timer.remainingSeconds % 60;
    final accentColor = timer.remainingSeconds <= 10
        ? context.dangerColor
        : context.successColor;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: accentColor.withValues(alpha: 0.08),
      borderColor: accentColor.withValues(alpha: 0.35),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_rounded, color: accentColor, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'DİNLENME SAYACI',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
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
          const SizedBox(height: AppSpacing.md),
          Text(
            '$mins:${secs.toString().padLeft(2, '0')}',
            style: AppFonts.barlowCondensed(
              fontSize: 44,
              color: accentColor,
              letterSpacing: 2,
              height: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadius.pillBorder,
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: context.surfaceElevatedColor,
              color: accentColor,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            timer.remainingSeconds > 0
                ? 'Hazır olduğunuzda bir sonraki sete başlayın'
                : 'Dinlenme tamamlandı.',
            style: AppFonts.nunito(
              fontSize: 11,
              color: context.mutedTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
