import 'package:flutter/material.dart';

import '../models/exercise_log.dart';

// ─────────────────────────────────────────────────────────────
// RANK SERVICE
// Sezon tabanlı rütbe sistemi:
//   Bronze 1-2-3 → Silver 1-2-3 → Gold 1-2-3 →
//   Diamond 1-2-3 → Nova 1-2-3 → Astra
//
// Rütbe metriği: Toplam Hacim = Σ (kilo × tekrar)
// Sezon: Her 45 günde bir sıfırlanır (2026-S1, 2026-S2...)
// ─────────────────────────────────────────────────────────────

class RankService {
  /// Tek seferde eklenebilecek maksimum sezon hacmi (hile sınırı).
  static const double maxVolumeDeltaPerSession = 100000;

  /// Sezon hesaplama başlangıç tarihi (Epoch)
  static final DateTime epoch = DateTime(2026, 1, 1);

  /// Bir sezonun gün cinsinden süresi (45 gün)
  static const int seasonDurationDays = 45;

  // ── Rütbe basamakları (sıra önemli — düşükten yükseğe) ──
  // 45 günlük periyot için orijinal limitler 1/4 oranında düşürülmüştür.
  static const List<Map<String, dynamic>> ranks = [
    {'name': 'Bronze 1',  'minVolume': 0},
    {'name': 'Bronze 2',  'minVolume': 1250},
    {'name': 'Bronze 3',  'minVolume': 3750},
    {'name': 'Silver 1',  'minVolume': 7500},
    {'name': 'Silver 2',  'minVolume': 17500},
    {'name': 'Silver 3',  'minVolume': 30000},
    {'name': 'Gold 1',    'minVolume': 50000},
    {'name': 'Gold 2',    'minVolume': 87500},
    {'name': 'Gold 3',    'minVolume': 125000},
    {'name': 'Diamond 1', 'minVolume': 187500},
    {'name': 'Diamond 2', 'minVolume': 250000},
    {'name': 'Diamond 3', 'minVolume': 325000},
    {'name': 'Nova 1',    'minVolume': 412500},
    {'name': 'Nova 2',    'minVolume': 500000},
    {'name': 'Nova 3',    'minVolume': 625000},
    {'name': 'Astra',     'minVolume': 750000},
  ];

  static int _getCurrentSeasonNumber(DateTime date) {
    final diff = date.difference(epoch).inDays;
    if (diff < 0) return 1;
    return (diff / seasonDurationDays).floor() + 1;
  }

  // ── Aktif sezon ID'si ──
  // Epoch tarihinden itibaren 45 günlük periyotlarla "2026-S<SezonNo>" formatında döner.
  static String getCurrentSeasonId() {
    final now = DateTime.now();
    final seasonNumber = _getCurrentSeasonNumber(now);
    return '${epoch.year}-S$seasonNumber';
  }

  static double calculateSessionVolume(Iterable<WorkoutSet> setler) {
    return setler.fold(0.0, (total, s) => total + (s.kilo * s.tekrar));
  }

  static double clampVolumeDelta(double delta) {
    if (delta.isNaN || delta.isInfinite || delta < 0) return 0;
    if (delta > maxVolumeDeltaPerSession) return maxVolumeDeltaPerSession;
    return delta;
  }

  /// Firestore kullanıcı dokümanı için rütbe/PR güncellemelerini hesaplar.
  static Map<String, dynamic> buildRankUpdates({
    required Map<String, dynamic> userData,
    required double sessionVolume,
    required double volumeDelta,
    required String exerciseName,
    required double sessionMaxWeight,
  }) {
    final sanitizedDelta = clampVolumeDelta(volumeDelta);
    final activeSeason = getCurrentSeasonId();
    final storedSeason = userData['currentSeason'] as String? ?? '';
    final prRecordsRaw = userData['pr_records'];
    final prRecords = prRecordsRaw is Map
        ? Map<String, dynamic>.from(prRecordsRaw)
        : <String, dynamic>{};
    final currentPR = (prRecords[exerciseName] as num?)?.toDouble() ?? 0;

    final updates = <String, dynamic>{};
    final double newSeasonVolume;

    if (storedSeason != activeSeason) {
      updates['previousSeasonRank'] =
          userData['currentRank'] as String? ?? 'Bronze 1';
      updates['currentSeason'] = activeSeason;
      newSeasonVolume = sessionVolume.clamp(0, double.infinity);
    } else {
      final stored =
          (userData['currentSeasonVolume'] as num?)?.toDouble() ?? 0;
      newSeasonVolume =
          (stored + sanitizedDelta).clamp(0, double.infinity);
    }

    updates['currentSeasonVolume'] = newSeasonVolume;

    final newRank = getRankFromVolume(newSeasonVolume);
    updates['currentRank'] = newRank;

    final currentPeak = userData['peakRank'] as String? ?? 'Bronze 1';
    final currentPeakIdx =
        ranks.indexWhere((r) => r['name'] == currentPeak);
    final newRankIdx = ranks.indexWhere((r) => r['name'] == newRank);
    if (newRankIdx > currentPeakIdx) {
      updates['peakRank'] = newRank;
    }

    if (sessionMaxWeight > currentPR) {
      updates['pr_records.$exerciseName'] = sessionMaxWeight;
    }

    return updates;
  }

  // ── Hacimden rütbe hesapla ──
  static String getRankFromVolume(double volume) {
    String current = ranks.first['name'] as String;
    for (final rank in ranks) {
      if (volume >= (rank['minVolume'] as int)) {
        current = rank['name'] as String;
      } else {
        break;
      }
    }
    return current;
  }

  // ── Bir sonraki rütbeyi getir ──
  static Map<String, dynamic>? getNextRank(String currentRank) {
    final idx = ranks.indexWhere((r) => r['name'] == currentRank);
    if (idx == -1 || idx == ranks.length - 1) return null;
    return ranks[idx + 1];
  }

  // ── Mevcut rütbenin min hacmi ──
  static double getCurrentRankMinVolume(String currentRank) {
    final r = ranks.firstWhere(
      (r) => r['name'] == currentRank,
      orElse: () => ranks.first,
    );
    return (r['minVolume'] as int).toDouble();
  }

  // ── Bir sonraki rütbeye kalan hacim ──
  static double? volumeToNextRank(String currentRank, double currentVolume) {
    final next = getNextRank(currentRank);
    if (next == null) return null; // Already Astra
    return ((next['minVolume'] as int).toDouble() - currentVolume)
        .clamp(0, double.infinity);
  }

  // ── Bir sonraki rütbeye ilerleme oranı (0.0 – 1.0) ──
  static double progressToNextRank(String currentRank, double currentVolume) {
    final next = getNextRank(currentRank);
    if (next == null) return 1.0;

    final currentMin = getCurrentRankMinVolume(currentRank);
    final nextMin = (next['minVolume'] as int).toDouble();
    final range = nextMin - currentMin;
    if (range <= 0) return 1.0;

    return ((currentVolume - currentMin) / range).clamp(0.0, 1.0);
  }

  // ── Rütbe rengi ──
  static Color getRankColor(String rank) {
    if (rank == 'Astra') return const Color(0xFFFFB300);
    if (rank.startsWith('Nova'))    return const Color(0xFFE040FB);
    if (rank.startsWith('Diamond')) return const Color(0xFF00E5FF);
    if (rank.startsWith('Gold'))    return const Color(0xFFFFD600);
    if (rank.startsWith('Silver'))  return const Color(0xFFB0BEC5);
    return const Color(0xFFCD7F32); // Bronze
  }

  // ── Rütbe ikonu (emoji kaldırıldı) ──
  static String getRankEmoji(String rank) {
    return '';
  }

  // ── Rütbenin tier'ını geri döndür (görsel gradient için) ──
  static List<Color> getRankGradient(String rank) {
    if (rank == 'Astra') {
      return [const Color(0xFFFFF176), const Color(0xFFF57C00)];
    }
    if (rank.startsWith('Nova')) {
      return [const Color(0xFFE040FB), const Color(0xFF7B1FA2)];
    }
    if (rank.startsWith('Diamond')) {
      return [const Color(0xFF00E5FF), const Color(0xFF0288D1)];
    }
    if (rank.startsWith('Gold')) {
      return [const Color(0xFFFFD600), const Color(0xFFFF8F00)];
    }
    if (rank.startsWith('Silver')) {
      return [const Color(0xFFCFD8DC), const Color(0xFF78909C)];
    }
    // Bronze
    return [const Color(0xFFCD7F32), const Color(0xFF795548)];
  }

  // ── Hacmi okunabilir formata çevir ──
  static String formatVolume(double volume) {
    if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(1)}M kg';
    }
    if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(1)}K kg';
    }
    return '${volume.toInt()} kg';
  }

  // ── Sezon adını güzel formatta döndür ──
  static String getSeasonDisplayName(String seasonId) {
    final parts = seasonId.split('-');
    if (parts.length != 2) return seasonId;
    final year = parts[0];
    if (parts[1].startsWith('M')) {
      final mStr = parts[1].replaceFirst('M', '');
      final m = int.tryParse(mStr) ?? 1;
      final turkishMonths = [
        'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
        'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
      ];
      final monthName = turkishMonths[m - 1];
      return '$monthName $year Sezonu';
    } else if (parts[1].startsWith('S')) {
      final sStr = parts[1].substring(1);
      return '$sStr. Sezon • $year';
    } else {
      // Fallback for old formats
      final half = parts[1] == 'S1' ? '1' : '2';
      return 'Sezon $half • $year';
    }
  }

  static DateTime getSeasonEndDate() {
    final now = DateTime.now();
    final seasonNumber = _getCurrentSeasonNumber(now);
    final end = epoch.add(Duration(days: seasonNumber * seasonDurationDays));
    return DateTime(end.year, end.month, end.day, 23, 59, 59).subtract(const Duration(days: 1));
  }

  static String getSeasonEndDateString() {
    final endDate = getSeasonEndDate();
    final gun = endDate.day.toString().padLeft(2, '0');
    final ay = endDate.month.toString().padLeft(2, '0');
    final yil = endDate.year;
    return "$gun.$ay.$yil";
  }
}
