import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:astralift/core/theme/app_fonts.dart';


import '../../../core/models/exercise_log.dart';
import '../../../core/security/input_validator.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/rest_timer_manager.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/screen_logger.dart';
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
  bool _isLoading = false;

  // ── Rest Timer ──
  int _selectedRestDuration = 90; // seconds

  @override
  void initState() {
    super.initState();
    _loadTodayLog();
  }

  Future<void> _loadTodayLog() async {
    AppLogger.action('EgzersizLog', 'Bugünkü log yükleniyor: ${widget.hareketAdi}');
    setState(() => _isLoading = true);
    try {
      final log = await _dbService.getTodayExerciseLog(widget.uid, widget.hareketAdi);
      _setControllers.clear();
      _setCompleted.clear();
      if (log != null) {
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
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }


  void _ekleSet({required String defKilo, required String defTekrar, bool isCompleted = false}) {
    _setControllers.add({
      'kilo': TextEditingController(text: defKilo),
      'tekrar': TextEditingController(text: defTekrar),
    });
    _setCompleted.add(isCompleted);
  }

  @override
  void dispose() {
    for (final ctrMap in _setControllers) {
      ctrMap['kilo']?.dispose();
      ctrMap['tekrar']?.dispose();
    }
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
      if (RestTimerManager().isActive && RestTimerManager().exerciseName == widget.hareketAdi) {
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

      setler.add(WorkoutSet(
        setNo: setler.length + 1,
        kilo: kilo,
        tekrar: tekrar,
      ));
    }

    if (setler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('En az bir geçerli set girin.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    AppLogger.action('EgzersizLog', 'Kaydediliyor: ${widget.hareketAdi} (${setler.length} set)');
    setState(() => _isLoading = true);
    try {
      // ── Gerçekçi Ağırlık Kontrolü ──
      final validationError = await _dbService.validateRealisticWeights(
        widget.uid,
        widget.hareketAdi,
        setler,
      );
      if (validationError != null && mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validationError),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }

      // Check for PR before saving
      final prKilo = await _dbService.checkForPR(
        widget.uid,
        widget.hareketAdi,
        maxKiloThisSession,
      );

      await _dbService.saveExerciseLog(widget.uid, widget.hareketAdi, setler);

      if (mounted) {
        Navigator.pop(context);

        if (prKilo != null) {
          // Show PR celebration dialog — use a post-frame callback
          // to avoid using BuildContext across async gap
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              showDialog(
                context: context,
                builder: (ctx) => PrKutlamaDiyalogu(
                  hareketAdi: widget.hareketAdi,
                  prKilo: prKilo,
                ),
              );
            }
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${widget.hareketAdi} başarıyla kaydedildi!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e, st) {
      AppLogger.error('EgzersizLog', 'Kaydetme hatası', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF111111),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: Colors.white24,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                ExerciseIcon(kasGrubu: widget.kasGrubu, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.hareketAdi.toUpperCase(),
                    style: AppFonts.barlowCondensed(
                      fontSize: 26,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Son Antrenman Verisi
            StreamBuilder<ExerciseLog?>(
              stream: _dbService.streamLastExerciseLog(widget.uid, widget.hareketAdi),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data != null) {
                  final lastLog = snapshot.data!;
                  final dateStr =
                      "${lastLog.tarih.day.toString().padLeft(2, '0')}.${lastLog.tarih.month.toString().padLeft(2, '0')}.${lastLog.tarih.year}";
                  final setDetailList = lastLog.setler
                      .map((s) => "S${s.setNo}: ${s.kilo.toString().replaceAll(RegExp(r'\.0$'), '')}kg x ${s.tekrar}")
                      .join(' | ');

                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0xFF42A5F5).withValues(alpha: 0.05),
                      border: Border.all(color: const Color(0xFF42A5F5).withValues(alpha: 0.15)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history_rounded, color: Color(0xFF42A5F5), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'SON ANTRENMANIN ($dateStr)',
                              style: AppFonts.nunito(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF42A5F5),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          setDetailList,
                          style: AppFonts.nunito(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(color: Color(0xFFAB47BC)),
                ),
              )
            else
              Column(
                children: [
                  // Set tablosu başlıkları
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 40,
                          child: Text(
                            'SET',
                            style: AppFonts.nunito(
                                fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white38),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'KİLO (KG)',
                            style: AppFonts.nunito(
                                fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white38),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'TEKRAR',
                            style: AppFonts.nunito(
                                fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white38),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  const SizedBox(height: 8),

                  // Set Listesi
                  ...List.generate(_setControllers.length, (index) {
                    final kiloCtr = _setControllers[index]['kilo']!;
                    final tekrarCtr = _setControllers[index]['tekrar']!;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          // Set No
                          SizedBox(
                            width: 32,
                            child: Center(
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _setCompleted[index]
                                      ? const Color(0xFF26A69A).withValues(alpha: 0.15)
                                      : const Color(0xFFAB47BC).withValues(alpha: 0.15),
                                  border: Border.all(
                                    color: _setCompleted[index]
                                        ? const Color(0xFF26A69A).withValues(alpha: 0.4)
                                        : const Color(0xFFAB47BC).withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: AppFonts.barlowCondensed(
                                      fontSize: 13,
                                      color: _setCompleted[index]
                                          ? const Color(0xFF26A69A)
                                          : const Color(0xFFAB47BC),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Kilo
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: _setCompleted[index]
                                    ? const Color(0xFF26A69A).withValues(alpha: 0.05)
                                    : Colors.white.withValues(alpha: 0.03),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _setCompleted[index]
                                      ? const Color(0xFF26A69A).withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                              child: TextField(
                                controller: kiloCtr,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                                ],
                                textAlign: TextAlign.center,
                                style: AppFonts.barlowCondensed(fontSize: 18, color: Colors.white),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText: '0',
                                  hintStyle: TextStyle(color: Colors.white24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Tekrar
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: _setCompleted[index]
                                    ? const Color(0xFF26A69A).withValues(alpha: 0.05)
                                    : Colors.white.withValues(alpha: 0.03),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _setCompleted[index]
                                      ? const Color(0xFF26A69A).withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.06),
                                ),
                              ),
                              child: TextField(
                                controller: tekrarCtr,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                textAlign: TextAlign.center,
                                style: AppFonts.barlowCondensed(fontSize: 18, color: Colors.white),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  hintText: '0',
                                  hintStyle: TextStyle(color: Colors.white24),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Check Butonu
                          SizedBox(
                            width: 36,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                _setCompleted[index]
                                    ? Icons.check_circle_rounded
                                    : Icons.check_circle_outline_rounded,
                                color: _setCompleted[index]
                                    ? const Color(0xFF26A69A)
                                    : Colors.white30,
                                size: 24,
                              ),
                              onPressed: () => _toggleSetCompletion(index),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Sil
                          SizedBox(
                            width: 28,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.remove_circle_outline_rounded,
                                  color: Colors.redAccent, size: 20),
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
                                    const SnackBar(
                                      content: Text('En az 1 set bulunmalıdır.'),
                                      backgroundColor: Colors.redAccent,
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
                  const SizedBox(height: 16),

                  // ── DİNLENME SAYACI ──
                  ListenableBuilder(
                    listenable: RestTimerManager(),
                    builder: (context, child) {
                      final timer = RestTimerManager();
                      final isThisExerciseTimer = timer.isActive && timer.exerciseName == widget.hareketAdi;
                      return Column(
                        children: [
                          _buildRestTimerButtons(),
                          if (isThisExerciseTimer) ...[
                            const SizedBox(height: 16),
                            _buildRestTimer(timer),
                          ],
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // Set Ekle ve Kaydet Butonları
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _ekleSet(defKilo: '', defTekrar: '', isCompleted: false);
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFAB47BC),
                          side: const BorderSide(color: Color(0xFFAB47BC), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(
                          'SET EKLE',
                          style: AppFonts.barlowCondensed(fontSize: 14, letterSpacing: 1),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _kaydet,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF42A5F5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'KAYDET',
                                style: AppFonts.barlowCondensed(
                                  fontSize: 16,
                                  color: Colors.white,
                                  letterSpacing: 2,
                                ),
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

  String _formatDuration(int sn) {
    if (sn == 90) return '1.5dk';
    if (sn >= 60) {
      final mins = sn ~/ 60;
      final secs = sn % 60;
      final secsStr = secs > 0 ? '${secs}sn' : '';
      return '$mins' 'dk$secsStr';
    }
    return '${sn}sn';
  }

  Widget _buildRestTimerButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.timer_outlined, color: Colors.white30, size: 14),
            const SizedBox(width: 6),
            Text(
              'DİNLENME SÜRESİ SEÇİN',
              style: AppFonts.nunito(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white30,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ...[30, 60, 90, 120, 180].map((sn) {
              final isSelected = _selectedRestDuration == sn;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedRestDuration = sn;
                  });
                  if (RestTimerManager().isActive && RestTimerManager().exerciseName == widget.hareketAdi) {
                    RestTimerManager().startTimer(widget.hareketAdi, widget.kasGrubu, sn);
                  }
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: isSelected
                        ? const Color(0xFF26A69A).withValues(alpha: 0.15)
                        : Colors.white.withValues(alpha: 0.04),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF26A69A)
                          : Colors.white.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    _formatDuration(sn),
                    style: AppFonts.nunito(
                      fontSize: 11,
                      color: isSelected ? const Color(0xFF26A69A) : Colors.white54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }),
            
            const Spacer(),
            
            // MANUAL START BUTTON
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                RestTimerManager().startTimer(
                  widget.hareketAdi,
                  widget.kasGrubu,
                  _selectedRestDuration,
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFF26A69A),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF26A69A).withValues(alpha: 0.3),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                    const SizedBox(width: 3),
                    Text(
                      'BAŞLAT',
                      style: AppFonts.barlowCondensed(
                        fontSize: 12,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRestTimer(RestTimerManager timer) {
    final progress = timer.remainingSeconds / timer.totalSeconds;
    final mins = timer.remainingSeconds ~/ 60;
    final secs = timer.remainingSeconds % 60;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF26A69A).withValues(alpha: 0.08),
        border: Border.all(color: const Color(0xFF26A69A).withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_rounded, color: Color(0xFF26A69A), size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'DİNLENME SAYACI',
                    style: AppFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF26A69A),
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => timer.stopTimer(),
                child: const Icon(Icons.close_rounded, color: Colors.white30, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$mins:${secs.toString().padLeft(2, '0')}',
            style: AppFonts.barlowCondensed(
              fontSize: 48,
              color: timer.remainingSeconds <= 10
                  ? Colors.redAccent
                  : const Color(0xFF26A69A),
              letterSpacing: 2,
              height: 1,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white10,
              color: timer.remainingSeconds <= 10
                  ? Colors.redAccent
                  : const Color(0xFF26A69A),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            timer.remainingSeconds > 0 ? 'Hazir oldugunuzda bir sonraki sete baslayin' : 'Dinlenme tamamlandi.',
            style: AppFonts.nunito(
              fontSize: 11,
              color: Colors.white38,
            ),
          ),
        ],
      ),
    );
  }
}
