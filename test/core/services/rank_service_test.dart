import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/models/exercise_log.dart';
import 'package:astralift/core/services/rank_service.dart';

void main() {
  group('RankService', () {
    test('getRankFromVolume returns correct 45-day tiers', () {
      expect(RankService.getRankFromVolume(0), 'Bronze 1');
      expect(RankService.getRankFromVolume(1249), 'Bronze 1');
      expect(RankService.getRankFromVolume(1250), 'Bronze 2');
      expect(RankService.getRankFromVolume(3749), 'Bronze 2');
      expect(RankService.getRankFromVolume(3750), 'Bronze 3');
      expect(RankService.getRankFromVolume(5000), 'Bronze 3');
      expect(RankService.getRankFromVolume(7500), 'Silver 1');
      expect(RankService.getRankFromVolume(750000), 'Astra');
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
      expect(RankService.clampVolumeDelta(double.nan), 0);
      expect(RankService.clampVolumeDelta(double.infinity), 0);
      expect(RankService.clampVolumeDelta(500), 500);
      expect(
        RankService.clampVolumeDelta(200000),
        RankService.maxVolumeDeltaPerSession,
      );
    });

    test('buildRankUpdates increases season volume and rank', () {
      final bronze2Updates = RankService.buildRankUpdates(
        userData: {
          'currentSeason': RankService.getCurrentSeasonId(),
          'currentSeasonVolume': 0,
          'currentRank': 'Bronze 1',
          'peakRank': 'Bronze 1',
          'pr_records': {},
        },
        sessionVolume: 1500,
        volumeDelta: 1500,
        exerciseName: 'Bench Press',
        sessionMaxWeight: 80,
      );

      expect(bronze2Updates['currentRank'], 'Bronze 2');
      expect(bronze2Updates['peakRank'], 'Bronze 2');
      expect(bronze2Updates['currentSeasonVolume'], 1500);
      expect(bronze2Updates['pr_records.Bench Press'], 80);

      final bronze3Updates = RankService.buildRankUpdates(
        userData: {
          'currentSeason': RankService.getCurrentSeasonId(),
          'currentSeasonVolume': 0,
          'currentRank': 'Bronze 1',
          'peakRank': 'Bronze 1',
          'pr_records': {},
        },
        sessionVolume: 6000,
        volumeDelta: 6000,
        exerciseName: 'Squat (Back Squat)',
        sessionMaxWeight: 120,
      );

      expect(bronze3Updates['currentRank'], 'Bronze 3');
      expect(bronze3Updates['peakRank'], 'Bronze 3');
      expect(bronze3Updates['currentSeasonVolume'], 6000);
      expect(bronze3Updates['pr_records.Squat (Back Squat)'], 120);
    });

    test('progressToNextRank calculates ratio against 45-day thresholds', () {
      final bronze1Progress = RankService.progressToNextRank('Bronze 1', 625);
      expect(bronze1Progress, greaterThan(0));
      expect(bronze1Progress, lessThan(1));
      expect(bronze1Progress, closeTo(0.5, 0.0001));

      final bronze2Progress = RankService.progressToNextRank('Bronze 2', 2500);
      expect(bronze2Progress, greaterThan(0));
      expect(bronze2Progress, lessThan(1));
      expect(bronze2Progress, closeTo(0.5, 0.0001));

      final bronze3Progress = RankService.progressToNextRank('Bronze 3', 5625);
      expect(bronze3Progress, greaterThan(0));
      expect(bronze3Progress, lessThan(1));
      expect(bronze3Progress, closeTo(0.5, 0.0001));

      expect(RankService.progressToNextRank('Astra', 800000), 1.0);
    });

    test('volumeToNextRank returns remaining volume for current tier', () {
      expect(RankService.volumeToNextRank('Bronze 1', 500), 750);
      expect(RankService.volumeToNextRank('Bronze 2', 2000), 1750);
      expect(RankService.volumeToNextRank('Bronze 3', 5000), 2500);
      expect(RankService.volumeToNextRank('Astra', 900000), isNull);
    });
  });
}
