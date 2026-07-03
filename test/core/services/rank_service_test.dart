import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/models/exercise_log.dart';
import 'package:astralift/core/services/rank_service.dart';

void main() {
  group('RankService', () {
    test('getRankFromVolume returns correct tiers', () {
      expect(RankService.getRankFromVolume(0), 'Bronze 1');
      expect(RankService.getRankFromVolume(5000), 'Bronze 2');
      expect(RankService.getRankFromVolume(15000000), 'Astra');
    });

    test('calculateSessionVolume sums kilo x tekrar', () {
      final volume = RankService.calculateSessionVolume([
        WorkoutSet(setNo: 1, kilo: 100, tekrar: 5),
        WorkoutSet(setNo: 2, kilo: 80, tekrar: 8),
      ]);
      expect(volume, 1140);
    });

    test('clampVolumeDelta blocks negative and excessive values', () {
      expect(RankService.clampVolumeDelta(-100), 0);
      expect(RankService.clampVolumeDelta(500), 500);
      expect(
        RankService.clampVolumeDelta(200000),
        RankService.maxVolumeDeltaPerSession,
      );
    });

    test('buildRankUpdates increases season volume and rank', () {
      final updates = RankService.buildRankUpdates(
        userData: {
          'currentSeason': RankService.getCurrentSeasonId(),
          'currentSeasonVolume': 0,
          'currentRank': 'Bronze 1',
          'peakRank': 'Bronze 1',
          'pr_records': {},
        },
        sessionVolume: 6000,
        volumeDelta: 6000,
        exerciseName: 'Squat',
        sessionMaxWeight: 120,
      );

      expect(updates['currentRank'], 'Bronze 2');
      expect(updates['currentSeasonVolume'], 6000);
      expect(updates['pr_records.Squat'], 120);
    });

    test('progressToNextRank stays between 0 and 1', () {
      final progress =
          RankService.progressToNextRank('Bronze 1', 2500);
      expect(progress, greaterThan(0));
      expect(progress, lessThan(1));
    });
  });
}
