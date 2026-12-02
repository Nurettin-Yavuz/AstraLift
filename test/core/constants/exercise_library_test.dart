import 'package:flutter_test/flutter_test.dart';
import 'package:astralift/core/constants/exercise_library.dart';

void main() {
  group('ExerciseLibrary', () {
    test('filterExercises searches across muscle groups', () {
      final results = ExerciseLibrary.filterExercises(
        searchQuery: 'squat',
        secilenKasGrubu: 'Hepsi',
        secilenGun: 'Pazartesi',
        gunKaslari: const [],
        isHareketSecili: (_) => true,
      );

      expect(
        results.any((e) => (e['ad'] as String).contains('Squat')),
        isTrue,
      );
      expect(
        results.any((e) => e['ad'] == 'Squat (Back Squat)'),
        isTrue,
      );
      expect(results.every((e) => e.containsKey('kas')), isTrue);
    });

    test('filterExercises respects program day muscle groups', () {
      final results = ExerciseLibrary.filterExercises(
        searchQuery: '',
        secilenKasGrubu: 'Program',
        secilenGun: 'Pazartesi',
        gunKaslari: const ['Göğüs'],
        isHareketSecili: (ad) => ad == 'Bench Press',
      );

      expect(results.length, 1);
      expect(results.first['ad'], 'Bench Press');
      expect(results.first['kas'], 'Göğüs');
    });
  });
}
