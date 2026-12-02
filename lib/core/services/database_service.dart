import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/exercise_log.dart';
import '../security/input_validator.dart';
import '../utils/app_logger.dart';
import 'rank_service.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  static final StreamController<void> _changeNotifier = StreamController<void>.broadcast();

  static void notifyChanges() {
    _changeNotifier.add(null);
  }

  // Create or Update entire User Profile
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      await _supabase.from('profiles').upsert(profile.toMap());
      AppLogger.success('DB', 'Profil kaydedildi: ${profile.uid}');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Profil kaydetme hatası', e, st);
      rethrow;
    }
  }

  // Get User Profile once
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (data != null) {
        return UserProfile.fromMap(data);
      }
      return null;
    } catch (e, st) {
      AppLogger.error('DB', 'Profil okuma hatası ($uid)', e, st);
      rethrow;
    }
  }

  // Stream User Profile for real-time updates
  Stream<UserProfile?> streamUserProfile(String uid) {
    late StreamController<UserProfile?> controller;
    StreamSubscription? subRealtime;
    StreamSubscription? subLocal;

    controller = StreamController<UserProfile?>(
      onListen: () {
        getUserProfile(uid).then((profile) {
          if (!controller.isClosed) controller.add(profile);
        }).catchError((Object e, StackTrace st) {
          AppLogger.error('DB', 'Profil akışı başlangıç okuma hatası ($uid)', e, st);
          if (!controller.isClosed) controller.add(null);
        });

        subRealtime = _supabase
            .from('profiles')
            .stream(primaryKey: ['id'])
            .eq('id', uid)
            .listen((event) {
              if (event.isNotEmpty && !controller.isClosed) {
                controller.add(UserProfile.fromMap(event.first));
              }
            }, onError: (err) {
              AppLogger.warn('DB', 'Realtime profiles stream hatası', err);
            });

        subLocal = _changeNotifier.stream.listen((_) {
          getUserProfile(uid).then((profile) {
            if (!controller.isClosed) controller.add(profile);
          }).catchError((Object e, StackTrace st) {
            AppLogger.error('DB', 'Profil akışı yerel yenileme hatası ($uid)', e, st);
          });
        });
      },
      onCancel: () async {
        await subRealtime?.cancel();
        await subLocal?.cancel();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream;
  }

  // Complete Profile Customization
  Future<void> completeProfile({
    required String uid,
    required double boy,
    required double kilo,
    required int sporGunu,
    required Map<String, List<String>> antrenmanProgrami,
    String? email,
    String? displayName,
    String? photoUrl,
  }) async {
    try {
      String safeName;
      if (displayName != null && displayName.trim().isNotEmpty && displayName.trim() != 'Sporcu') {
        safeName = InputValidator.sanitizeDisplayName(displayName);
      } else if (email != null && email.contains('@')) {
        final prefix = email.split('@')[0];
        safeName = prefix.isNotEmpty ? prefix : 'Sporcu';
      } else {
        safeName = 'Sporcu';
      }

      // Check if profile exists
      final existing = await getUserProfile(uid);

      if (existing == null) {
        await _supabase.from('profiles').insert({
          'id': uid,
          'email': email ?? '',
          'display_name': safeName,
          'boy': InputValidator.clampHeight(boy),
          'kilo': InputValidator.clampBodyWeight(kilo),
          'spor_gunu': sporGunu,
          'current_rank': 'Bronze 1',
          'is_profile_completed': true,
          'joined_at': DateTime.now().toIso8601String(),
          'antrenman_programi': antrenmanProgrami,
          'photo_url': photoUrl,
        });
      } else {
        await _supabase.from('profiles').update({
          'boy': InputValidator.clampHeight(boy),
          'kilo': InputValidator.clampBodyWeight(kilo),
          'spor_gunu': sporGunu.clamp(1, 7),
          'antrenman_programi': antrenmanProgrami,
          'is_profile_completed': true,
          'photo_url': photoUrl,
        }).eq('id', uid);
      }

      // Save initial weight entry to historical table
      await _supabase.from('kilo_history').insert({
        'user_id': uid,
        'kilo': InputValidator.clampBodyWeight(kilo),
        'tarih': DateTime.now().toIso8601String(),
      });
      AppLogger.success('DB', 'Profil tamamlandı: $uid');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Profil tamamlama hatası', e, st);
      rethrow;
    }
  }

  // Update isEmailVerified status
  Future<void> verifyUserEmail(String uid, {bool status = true}) async {
    try {
      await _supabase
          .from('profiles')
          .update({'is_email_verified': status})
          .eq('id', uid);
    } catch (e, st) {
      AppLogger.error('DB', 'E-posta doğrulama güncelleme hatası', e, st);
      rethrow;
    }
  }

  // Delete user profile document
  Future<void> deleteUserProfile(String uid) async {
    try {
      await _supabase.from('profiles').delete().eq('id', uid);
    } catch (e, st) {
      AppLogger.error('DB', 'Profil silme hatası', e, st);
      rethrow;
    }
  }

  // Update Profile Details, Program and Kilo History
  Future<void> updateProfile({
    required String uid,
    required String displayName,
    required double boy,
    required double kilo,
    required int sporGunu,
    required Map<String, List<String>> antrenmanProgrami,
    String? photoUrl,
  }) async {
    try {
      final now = DateTime.now();
      final existing = await getUserProfile(uid);
      final oldKilo = existing?.kilo;

      // 1. Update main fields
      await _supabase.from('profiles').update({
        'display_name': InputValidator.sanitizeDisplayName(displayName),
        'boy': InputValidator.clampHeight(boy),
        'kilo': InputValidator.clampBodyWeight(kilo),
        'spor_gunu': sporGunu.clamp(1, 7),
        'antrenman_programi': antrenmanProgrami,
        'photo_url': photoUrl,
      }).eq('id', uid);

      // 2. If kilo has changed (or if it's the first time), save to historical table
      if (oldKilo == null || oldKilo != kilo) {
        await _supabase.from('kilo_history').insert({
          'user_id': uid,
          'kilo': kilo,
          'tarih': now.toIso8601String(),
        });
      }
      AppLogger.success('DB', 'Profil güncellendi: $uid');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Profil güncelleme hatası', e, st);
      rethrow;
    }
  }

  Future<void> updateProfilePhoto(String uid, String? photoUrl) async {
    try {
      await _supabase
          .from('profiles')
          .update({'photo_url': photoUrl})
          .eq('id', uid);
      AppLogger.success('DB', 'Profil fotoğrafı güncellendi: $uid');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Profil fotoğrafı güncelleme hatası', e, st);
      rethrow;
    }
  }

  // Get Kilo Gecmisi once
  Future<List<Map<String, dynamic>>> getKiloGecmisi(String uid) async {
    try {
      final response = await _supabase
          .from('kilo_history')
          .select('kilo, tarih')
          .eq('user_id', uid)
          .order('tarih', ascending: false);
      return (response as List).map((item) => {
        'kilo': item['kilo'],
        'tarih': item['tarih'],
      }).toList();
    } catch (e, st) {
      AppLogger.error('DB', 'Kilo geçmişi okuma hatası', e, st);
      return [];
    }
  }

  // Stream Weight History
  Stream<List<Map<String, dynamic>>> streamKiloGecmisi(String uid) {
    late StreamController<List<Map<String, dynamic>>> controller;
    StreamSubscription? subRealtime;
    StreamSubscription? subLocal;

    controller = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        getKiloGecmisi(uid).then((history) {
          if (!controller.isClosed) controller.add(history);
        }).catchError((Object e, StackTrace st) {
          AppLogger.error('DB', 'Kilo geçmişi akışı başlangıç okuma hatası', e, st);
          if (!controller.isClosed) controller.add(const []);
        });

        subRealtime = _supabase
            .from('kilo_history')
            .stream(primaryKey: ['id'])
            .eq('user_id', uid)
            .order('tarih', ascending: false)
            .listen((event) {
              if (!controller.isClosed) {
                final mapped = event.map((item) => {
                  'kilo': item['kilo'],
                  'tarih': item['tarih'],
                }).toList();
                controller.add(mapped);
              }
            }, onError: (err) {
              AppLogger.warn('DB', 'Realtime kilo_history stream hatası', err);
            });

        subLocal = _changeNotifier.stream.listen((_) {
          getKiloGecmisi(uid).then((history) {
            if (!controller.isClosed) controller.add(history);
          }).catchError((Object e, StackTrace st) {
            AppLogger.error('DB', 'Kilo geçmişi akışı yerel yenileme hatası', e, st);
          });
        });
      },
      onCancel: () async {
        await subRealtime?.cancel();
        await subLocal?.cancel();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream;
  }

  List<WorkoutSet> _sanitizeWorkoutSets(List<WorkoutSet> setler) {
    if (setler.isEmpty) {
      throw ArgumentError('En az bir set gerekli.');
    }
    final limited = setler.take(20).toList();
    return limited
        .map(
          (s) => WorkoutSet(
            setNo: s.setNo.clamp(1, 20),
            kilo: InputValidator.clampWeight(s.kilo),
            tekrar: InputValidator.clampReps(s.tekrar),
          ),
        )
        .toList();
  }

  // Save Exercise Log (one document per exercise per day)
  Future<void> saveExerciseLog(String uid, String hareketAdi, List<WorkoutSet> setler) async {
    try {
      final sanitizedName = InputValidator.sanitizeExerciseName(hareketAdi);
      if (sanitizedName.isEmpty || sanitizedName.length > 100) {
        throw ArgumentError('Geçersiz hareket adı.');
      }
      final sanitizedSets = _sanitizeWorkoutSets(setler);

      final now = DateTime.now();
      final dayStart = DateTime(now.year, now.month, now.day);
      final dayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

      // Query daily log
      final logs = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .eq('hareket_adi', sanitizedName)
          .gte('tarih', dayStart.toIso8601String())
          .lte('tarih', dayEnd.toIso8601String());

      final sessionVolume = RankService.calculateSessionVolume(sanitizedSets);

      // Old session volume (if updating existing log today)
      double oldSessionVolume = 0;
      if (logs.isNotEmpty) {
        final oldSetler = logs.first['setler'] as List? ?? [];
        for (final s in oldSetler) {
          final k = (s['kilo'] as num?)?.toDouble() ?? 0;
          final t = (s['tekrar'] as num?)?.toInt() ?? 0;
          oldSessionVolume += k * t;
        }
      }

      final volumeDelta =
          RankService.clampVolumeDelta(sessionVolume - oldSessionVolume);
      final setlerMap = sanitizedSets.map((s) => s.toMap()).toList();

      if (logs.isNotEmpty) {
        await _supabase
            .from('exercise_logs')
            .update({
              'setler': setlerMap,
              'tarih': now.toIso8601String(),
            })
            .eq('id', logs.first['id']);
      } else {
        await _supabase.from('exercise_logs').insert({
          'user_id': uid,
          'hareket_adi': sanitizedName,
          'tarih': now.toIso8601String(),
          'setler': setlerMap,
        });
      }

      // Update User Profile details (Rank, Streaks, Volumes)
      final sessionMax = sanitizedSets.fold<double>(
        0,
        (m, s) => s.kilo > m ? s.kilo : m,
      );

      try {
        final rawProfile = await _supabase
            .from('profiles')
            .select()
            .eq('id', uid)
            .maybeSingle();

        if (rawProfile != null) {
          final userProfile = UserProfile.fromMap(rawProfile);
          // Re-create user data map for RankService compatibility
          final userData = {
            'currentSeason': userProfile.currentSeason,
            'currentSeasonVolume': userProfile.currentSeasonVolume,
            'currentRank': userProfile.currentRank,
            'peakRank': userProfile.peakRank,
            'previousSeasonRank': userProfile.previousSeasonRank,
            'pr_records': rawProfile['pr_records'] ?? {},
          };

          final userUpdates = RankService.buildRankUpdates(
            userData: userData,
            sessionVolume: sessionVolume,
            volumeDelta: volumeDelta,
            exerciseName: sanitizedName,
            sessionMaxWeight: sessionMax,
          );

          // STREAK
          final storedStreak = userProfile.streakCount;
          final lastWorkoutDate = userProfile.lastWorkoutDate;
          int newStreakCount = 1;
          DateTime newLastWorkoutDate = now;

          if (lastWorkoutDate != null) {
            final lastDate = _dateOnly(lastWorkoutDate);
            final todayDate = _dateOnly(now);
            final diffDays = todayDate.difference(lastDate).inDays;

            if (diffDays == 0) {
              newStreakCount = storedStreak > 0 ? storedStreak : 1;
            } else if (diffDays == 1) {
              newStreakCount = storedStreak + 1;
            } else {
              newStreakCount = 1;
            }
          }

          userUpdates['streakCount'] = newStreakCount;
          userUpdates['lastWorkoutDate'] = newLastWorkoutDate.toIso8601String();

          // WEEKLY VOLUME
          final currentWeek = _getWeekOfYearId(now);
          final storedWeek = userProfile.lastActiveWeek;
          final storedWeeklyVol = userProfile.weeklyVolume;
          final storedWeeklySets = userProfile.weeklySetsCount;

          double newWeeklyVol = 0.0;
          int newWeeklySets = 0;

          if (storedWeek != currentWeek) {
            newWeeklyVol = sessionVolume;
            newWeeklySets = sanitizedSets.length;
          } else {
            final int oldSetsCount = logs.isNotEmpty
                ? (logs.first['setler'] as List? ?? []).length
                : 0;
            final int setsDelta = sanitizedSets.length - oldSetsCount;

            newWeeklyVol = (storedWeeklyVol + volumeDelta).clamp(0.0, double.infinity);
            newWeeklySets = (storedWeeklySets + setsDelta).clamp(0, 9999);
          }

          userUpdates['weeklyVolume'] = newWeeklyVol;
          userUpdates['weeklySetsCount'] = newWeeklySets;
          userUpdates['lastActiveWeek'] = currentWeek;

          // Convert camelCase keys to snake_case table columns & map dot-notation
          final Map<String, dynamic> cleanUpdates = {};
          Map<String, dynamic>? newPrRecords;
          
          userUpdates.forEach((key, value) {
            if (key.startsWith('pr_records.')) {
              final exerciseKey = key.substring('pr_records.'.length);
              newPrRecords ??= Map<String, dynamic>.from(userData['pr_records'] as Map? ?? {});
              newPrRecords![exerciseKey] = value;
            } else {
              cleanUpdates[_camelToSnake(key)] = value;
            }
          });

          if (newPrRecords != null) {
            cleanUpdates['pr_records'] = newPrRecords;
          }

          await _supabase.from('profiles').update(cleanUpdates).eq('id', uid);
        }
      } catch (e) {
        AppLogger.warn('DB', 'Rütbe/streak güncelleme hatası (kritik değil)', e);
      }
      AppLogger.success('DB', 'Egzersiz logu kaydedildi: $sanitizedName (${sanitizedSets.length} set)');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Egzersiz logu kaydetme hatası', e, st);
      rethrow;
    }
  }

  // Get Today's exercise log for the modal initialization
  Future<ExerciseLog?> getTodayExerciseLog(String uid, String hareketAdi) async {
    try {
      final now = DateTime.now();
      final dayStart = DateTime(now.year, now.month, now.day);
      final dayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

      final response = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .eq('hareket_adi', hareketAdi)
          .gte('tarih', dayStart.toIso8601String())
          .lte('tarih', dayEnd.toIso8601String())
          .maybeSingle();

      if (response != null) {
        return ExerciseLog.fromMap(response, response['id']);
      }
      return null;
    } catch (e, st) {
      AppLogger.error('DB', 'Bugünkü egzersiz logu okuma hatası', e, st);
      return null;
    }
  }

  // Get all exercise logs once
  Future<List<ExerciseLog>> getAllExerciseLogsOnce(String uid) async {
    try {
      final response = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .order('tarih', ascending: false);
      return (response as List).map((doc) => ExerciseLog.fromMap(doc, doc['id'])).toList();
    } catch (e, st) {
      AppLogger.error('DB', 'Tüm egzersiz logları okuma hatası', e, st);
      return [];
    }
  }

  // Get last exercise log for a specific movement
  Future<ExerciseLog?> getLastExerciseLog(String uid, String hareketAdi) async {
    try {
      final response = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .eq('hareket_adi', hareketAdi)
          .order('tarih', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response != null) {
        return ExerciseLog.fromMap(response, response['id']);
      }
      return null;
    } catch (e, st) {
      AppLogger.error('DB', 'Son egzersiz logu okuma hatası', e, st);
      return null;
    }
  }

  // Get exercise logs for a specific day
  Future<List<ExerciseLog>> getDailyExerciseLogs(String uid, DateTime date) async {
    try {
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);

      final response = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .gte('tarih', dayStart.toIso8601String())
          .lte('tarih', dayEnd.toIso8601String())
          .order('tarih', ascending: false);

      return (response as List)
          .map((doc) => ExerciseLog.fromMap(doc, doc['id']))
          .toList();
    } catch (e, st) {
      AppLogger.error('DB', 'Günlük egzersiz logları okuma hatası', e, st);
      return [];
    }
  }

  // Stream Last Exercise Log
  Stream<ExerciseLog?> streamLastExerciseLog(String uid, String hareketAdi) {
    late StreamController<ExerciseLog?> controller;
    StreamSubscription? subRealtime;
    StreamSubscription? subLocal;

    controller = StreamController<ExerciseLog?>(
      onListen: () {
        getLastExerciseLog(uid, hareketAdi).then((log) {
          if (!controller.isClosed) controller.add(log);
        }).catchError((Object e, StackTrace st) {
          AppLogger.error('DB', 'Son egzersiz log akışı başlangıç okuma hatası', e, st);
          if (!controller.isClosed) controller.add(null);
        });

        subRealtime = _supabase
            .from('exercise_logs')
            .stream(primaryKey: ['id'])
            .eq('user_id', uid)
            .listen((event) {
              if (!controller.isClosed) {
                final matching = event
                    .where((doc) => doc['hareket_adi'] == hareketAdi)
                    .map((doc) => ExerciseLog.fromMap(doc, doc['id']))
                    .toList();
                if (matching.isEmpty) {
                  controller.add(null);
                  return;
                }
                matching.sort((a, b) => b.tarih.compareTo(a.tarih));
                controller.add(matching.first);
              }
            }, onError: (err) {
              AppLogger.warn('DB', 'Realtime son egzersiz log stream hatası', err);
            });

        subLocal = _changeNotifier.stream.listen((_) {
          getLastExerciseLog(uid, hareketAdi).then((log) {
            if (!controller.isClosed) controller.add(log);
          }).catchError((Object e, StackTrace st) {
            AppLogger.error('DB', 'Son egzersiz log akışı yerel yenileme hatası', e, st);
          });
        });
      },
      onCancel: () async {
        await subRealtime?.cancel();
        await subLocal?.cancel();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream;
  }

  // Stream Daily Exercise Logs
  Stream<List<ExerciseLog>> streamDailyExerciseLogs(String uid, DateTime date) {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);

    late StreamController<List<ExerciseLog>> controller;
    StreamSubscription? subRealtime;
    StreamSubscription? subLocal;

    List<ExerciseLog> filterDaily(List<ExerciseLog> list) {
      return list
          .where((log) => log.tarih.isAfter(dayStart.subtract(const Duration(seconds: 1))) && 
                          log.tarih.isBefore(dayEnd.add(const Duration(seconds: 1))))
          .toList();
    }

    controller = StreamController<List<ExerciseLog>>(
      onListen: () {
        getDailyExerciseLogs(uid, date).then((logs) {
          if (!controller.isClosed) {
            controller.add(logs);
          }
        }).catchError((Object e, StackTrace st) {
          AppLogger.error('DB', 'Günlük egzersiz log akışı başlangıç okuma hatası', e, st);
          if (!controller.isClosed) controller.add(const []);
        });

        subRealtime = _supabase
            .from('exercise_logs')
            .stream(primaryKey: ['id'])
            .eq('user_id', uid)
            .listen((event) {
              if (!controller.isClosed) {
                final list = event
                    .map((doc) => ExerciseLog.fromMap(doc, doc['id']))
                    .toList();
                controller.add(filterDaily(list));
              }
            }, onError: (err) {
              AppLogger.warn('DB', 'Realtime günlük log stream hatası', err);
            });

        subLocal = _changeNotifier.stream.listen((_) {
          getDailyExerciseLogs(uid, date).then((logs) {
            if (!controller.isClosed) {
              controller.add(logs);
            }
          }).catchError((Object e, StackTrace st) {
            AppLogger.error('DB', 'Günlük egzersiz log akışı yerel yenileme hatası', e, st);
          });
        });
      },
      onCancel: () async {
        await subRealtime?.cancel();
        await subLocal?.cancel();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream;
  }

  // Stream All Exercise Logs
  Stream<List<ExerciseLog>> streamAllExerciseLogs(String uid) {
    late StreamController<List<ExerciseLog>> controller;
    StreamSubscription? subRealtime;
    StreamSubscription? subLocal;

    controller = StreamController<List<ExerciseLog>>(
      onListen: () {
        getAllExerciseLogsOnce(uid).then((list) {
          if (!controller.isClosed) {
            controller.add(list);
          }
        }).catchError((Object e, StackTrace st) {
          AppLogger.error('DB', 'Tüm egzersiz log akışı başlangıç okuma hatası', e, st);
          if (!controller.isClosed) controller.add(const []);
        });

        subRealtime = _supabase
            .from('exercise_logs')
            .stream(primaryKey: ['id'])
            .eq('user_id', uid)
            .listen((event) {
              if (!controller.isClosed) {
                final list = event.map((doc) => ExerciseLog.fromMap(doc, doc['id'])).toList();
                list.sort((a, b) => b.tarih.compareTo(a.tarih));
                controller.add(list);
              }
            }, onError: (err) {
              AppLogger.warn('DB', 'Realtime tüm log stream hatası', err);
            });

        subLocal = _changeNotifier.stream.listen((_) {
          getAllExerciseLogsOnce(uid).then((list) {
            if (!controller.isClosed) {
              controller.add(list);
            }
          }).catchError((Object e, StackTrace st) {
            AppLogger.error('DB', 'Tüm egzersiz log akışı yerel yenileme hatası', e, st);
          });
        });
      },
      onCancel: () async {
        await subRealtime?.cancel();
        await subLocal?.cancel();
        if (!controller.isClosed) {
          await controller.close();
        }
      },
    );

    return controller.stream;
  }

  // Toggle Exercise Selection
  Future<void> toggleExerciseSelection(String uid, String hareketAdi, List<String> currentSelection) async {
    try {
      final list = List<String>.from(currentSelection);
      if (list.contains(hareketAdi)) {
        list.remove(hareketAdi);
      } else {
        list.add(hareketAdi);
      }
      await _supabase.from('profiles').update({'secili_hareketler': list}).eq('id', uid);
      AppLogger.action('DB', 'Hareket seçimi güncellendi: $hareketAdi');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Hareket seçimi güncelleme hatası', e, st);
      rethrow;
    }
  }

  // Count consecutive workout days
  Future<int> getStreakCount(String uid) async {
    try {
      final userProfile = await getUserProfile(uid);
      if (userProfile == null) return 0;

      final storedStreak = userProfile.streakCount;
      final lastWorkoutDate = userProfile.lastWorkoutDate;
      if (lastWorkoutDate == null) return 0;

      final lastDate = _dateOnly(lastWorkoutDate);
      final todayDate = _dateOnly(DateTime.now());
      final diffDays = todayDate.difference(lastDate).inDays;

      if (diffDays <= 1) {
        return storedStreak;
      }
      return 0;
    } catch (e, st) {
      AppLogger.error('DB', 'Streak hesaplama hatası', e, st);
      return 0;
    }
  }

  // Check for PR
  Future<double?> checkForPR(String uid, String hareketAdi, double newKilo) async {
    try {
      if (newKilo <= 0) return null;
      
      final logs = await _supabase
          .from('exercise_logs')
          .select()
          .eq('user_id', uid)
          .eq('hareket_adi', hareketAdi);

      double maxKilo = 0;
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      for (final doc in logs) {
        final tarihStr = doc['tarih'] as String?;
        if (tarihStr != null) {
          final dt = DateTime.parse(tarihStr);
          if (!dt.isBefore(todayStart)) continue;
        }

        final setler = doc['setler'] as List? ?? [];
        for (final s in setler) {
          final k = (s['kilo'] as num?)?.toDouble() ?? 0;
          if (k > maxKilo) maxKilo = k;
        }
      }

      if (newKilo > maxKilo) return newKilo;
      return null;
    } catch (e, st) {
      AppLogger.error('DB', 'PR kontrol hatası', e, st);
      return null;
    }
  }

  // Get top users by total weekly volume
  Future<List<Map<String, dynamic>>> getLeaderboard({int limit = 20}) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select(
            'id, display_name, current_rank, last_active_week, weekly_volume, weekly_sets_count, is_premium',
          )
          .eq('is_profile_completed', true)
          .not('display_name', 'is', null)
          .neq('display_name', '')
          .limit(100);
      
      final List<Map<String, dynamic>> result = [];
      final now = DateTime.now();
      final currentWeek = _getWeekOfYearId(now);

      for (final userData in response) {
        if (userData['display_name'] == null || userData['display_name'] == '') continue;

        final uid = userData['id'] as String;
        final storedWeek = userData['last_active_week'] as String? ?? '';
        
        double weeklyVolume = 0;
        int totalSets = 0;

        if (storedWeek == currentWeek) {
          weeklyVolume = (userData['weekly_volume'] as num?)?.toDouble() ?? 0.0;
          totalSets = (userData['weekly_sets_count'] as num?)?.toInt() ?? 0;
        }

        result.add({
          'uid': uid,
          'displayName': userData['display_name'] as String? ?? 'Sporcu',
          'currentRank': userData['current_rank'] as String? ?? 'Bronze 1',
          'weeklyVolume': weeklyVolume,
          'totalSets': totalSets,
          'isPremium': userData['is_premium'] as bool? ?? false,
        });
      }

      result.sort((a, b) =>
          (b['weeklyVolume'] as double).compareTo(a['weeklyVolume'] as double));

      return result.take(limit).toList();
    } catch (e, st) {
      AppLogger.error('DB', 'Liderlik tablosu okuma hatası', e, st);
      return [];
    }
  }

  // Get top lifters per exercise (max weight)
  Future<List<Map<String, dynamic>>> getExerciseLeaderboard(
    String hareketAdi, {
    int limit = 20,
  }) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('id, display_name, current_rank, pr_records, is_premium')
          .eq('is_profile_completed', true)
          .not('display_name', 'is', null)
          .neq('display_name', '');
      final List<Map<String, dynamic>> result = [];

      for (final data in response) {
        final displayName = data['display_name'] as String? ?? '';
        if (displayName.isEmpty) continue;

        final prRecords = (data['pr_records'] as Map<String, dynamic>?) ?? {};
        final maxKilo = (prRecords[hareketAdi] as num?)?.toDouble() ?? 0;
        if (maxKilo <= 0) continue;

        result.add({
          'uid': data['id'] as String,
          'displayName': displayName,
          'currentRank': data['current_rank'] as String? ?? 'Bronze 1',
          'maxKilo': maxKilo,
          'isPremium': data['is_premium'] as bool? ?? false,
        });
      }

      result.sort((a, b) =>
          (b['maxKilo'] as double).compareTo(a['maxKilo'] as double));
      return result.take(limit).toList();
    } catch (e, st) {
      AppLogger.error('DB', 'Egzersiz liderlik tablosu okuma hatası', e, st);
      return [];
    }
  }

  // All Users PR records
  Future<List<Map<String, dynamic>>> getAllUsersPRRecords() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select(
            'id, display_name, current_rank, peak_rank, current_season_volume, photo_url, pr_records, is_premium',
          )
          .eq('is_profile_completed', true)
          .not('display_name', 'is', null)
          .neq('display_name', '');
      final List<Map<String, dynamic>> result = [];

      for (final data in response) {
        final displayName = data['display_name'] as String? ?? '';
        if (displayName.isEmpty) continue;

        final prRecords = (data['pr_records'] as Map<String, dynamic>?) ?? {};

        result.add({
          'uid': data['id'] as String,
          'displayName': displayName,
          'currentRank': data['current_rank'] as String? ?? 'Bronze 1',
          'peakRank': data['peak_rank'] as String? ?? data['current_rank'] as String? ?? 'Bronze 1',
          'currentSeasonVolume': (data['current_season_volume'] as num?)?.toDouble() ?? 0.0,
          'photoUrl': data['photo_url'] as String?,
          'prRecords': Map<String, double>.fromEntries(
            prRecords.entries.map(
              (e) => MapEntry(e.key, (e.value as num?)?.toDouble() ?? 0),
            ),
          ),
          'isPremium': data['is_premium'] as bool? ?? false,
        });
      }

      return result;
    } catch (e, st) {
      AppLogger.error('DB', 'Tüm kullanıcı PR kayıtları okuma hatası', e, st);
      return [];
    }
  }

  // Save feedback
  Future<void> sendFeedback({
    required String uid,
    required String tip,
    required String mesaj,
  }) async {
    try {
      final sanitizedMessage = mesaj.trim();
      if (sanitizedMessage.isEmpty) {
        throw ArgumentError('Geri bildirim mesajı boş olamaz.');
      }
      if (sanitizedMessage.length > 2000) {
        throw ArgumentError('Geri bildirim mesajı en fazla 2000 karakter olabilir.');
      }
      
      final validTypes = ['Dilek', 'Şikayet', 'Öneri', 'Hata Bildirimi'];
      if (!validTypes.contains(tip)) {
        throw ArgumentError('Geçersiz geri bildirim türü.');
      }

      await _supabase.from('feedback').insert({
        'user_id': uid,
        'tip': tip,
        'mesaj': sanitizedMessage,
        'tarih': DateTime.now().toIso8601String(),
        'durum': 'yapılmadı',
      });
      AppLogger.success('DB', 'Geri bildirim gönderildi: $tip');
    } catch (e, st) {
      AppLogger.error('DB', 'Geri bildirim kaydetme hatası', e, st);
      rethrow;
    }
  }

  Future<String?> validateRealisticWeights(String uid, String hareketAdi, List<WorkoutSet> setler) async {
    try {
      final rawProfile = await _supabase
          .from('profiles')
          .select('kilo, pr_records')
          .eq('id', uid)
          .maybeSingle();
          
      if (rawProfile == null) return null;
      
      final userKilo = (rawProfile['kilo'] as num?)?.toDouble() ?? 75.0;
      final prRecords = (rawProfile['pr_records'] as Map<String, dynamic>?) ?? {};
      final previousPR = (prRecords[hareketAdi] as num?)?.toDouble();
      
      for (final s in setler) {
        final error = InputValidator.validateWeightRealistic(
          setKilo: s.kilo,
          userKilo: userKilo,
          previousPR: previousPR,
          exerciseName: hareketAdi,
          tekrar: s.tekrar,
        );
        if (error != null) return error;
      }
      return null;
    } catch (e) {
      AppLogger.warn('DB', 'Gerçekçi ağırlık kontrolü hatası (pas geçiliyor)');
      return null;
    }
  }

  Future<void> upgradeToPremium(String uid) async {
    try {
      await _supabase.from('profiles').update({'is_premium': true}).eq('id', uid);
      AppLogger.success('DB', 'Kullanıcı Pro sürüme yükseltildi: $uid');
      notifyChanges();
    } catch (e, st) {
      AppLogger.error('DB', 'Premium yükseltme hatası', e, st);
      rethrow;
    }
  }

  // Helpers
  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String _getWeekOfYearId(DateTime date) {
    final jan1 = DateTime(date.year, 1, 1);
    final days = date.difference(jan1).inDays;
    final week = (days / 7).floor() + 1;
    return '${date.year}-W$week';
  }

  String _camelToSnake(String input) {
    return input
        .replaceAllMapped(RegExp(r'([A-Z])'), (Match m) => '_${m[1]!.toLowerCase()}')
        .toLowerCase();
  }
}
