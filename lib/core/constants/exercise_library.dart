class ExerciseLibrary {
  ExerciseLibrary._();

  static const List<String> gunler = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static const List<String> kasFiltreleri = [
    'Program',
    'Hepsi',
    'Göğüs',
    'Sırt',
    'Bacak',
    'Omuz',
    'Biceps',
    'Triceps',
    'Karın',
    'Kardiyo',
    'Kalistenik',
  ];

  static const Map<String, List<Map<String, dynamic>>> kasHareketleri = {
    'Göğüs': [
      {'ad': 'Bench Press'},
      {'ad': 'İnkline Bench Press (Barbell)'},
      {'ad': 'Decline Bench Press (Barbell)'},
      {'ad': 'İnkline Dumbbell Press'},
      {'ad': 'Flat Dumbbell Press'},
      {'ad': 'Decline Dumbbell Press'},
      {'ad': 'Peck Deck Fly'},
      {'ad': 'Kablo Fly (Cable Crossover)'},
      {'ad': 'Dumbbell Fly'},
      {'ad': 'Dumbbell Pullover'},
      {'ad': 'Chest Press Machine'},
      {'ad': 'Şınav (Push-Up)'},
      {'ad': 'Decline Press'},
      {'ad': 'Low-To-High Cable Fly'},
    ],
    'Sırt': [
      {'ad': 'Deadlift'},
      {'ad': 'Barbell Row'},
      {'ad': 'Lat Pulldown'},
      {'ad': 'Seated Cable Row'},
      {'ad': 'Barfiks (Pull-Up)'},
      {'ad': 'T-Bar Row'},
      {'ad': 'Dumbbell Row'},
      {'ad': 'Face Pull'},
      {'ad': 'Hyperextension (Sırt Esnetme)'},
      {'ad': 'Cable Pullover (Straight Arm)'},
      {'ad': 'Tek Kol Dumbbell Row'},
      {'ad': 'Pull-Over Machine'},
      {'ad': 'Rack Pull'},
      {'ad': 'Destekli Barfiks (Assisted Pull-Up)'},
    ],
    'Bacak': [
      {'ad': 'Squat (Back Squat)'},
      {'ad': 'Front Squat'},
      {'ad': 'Leg Press'},
      {'ad': 'Romanian Deadlift'},
      {'ad': 'Leg Extension'},
      {'ad': 'Leg Curl (Yatarak/Oturarak)'},
      {'ad': 'Lunge (Dumbbell/Barbell)'},
      {'ad': 'Calf Raise (Ayakta/Oturarak)'},
      {'ad': 'Hip Thrust'},
      {'ad': 'Bulgarian Split Squat'},
      {'ad': 'Goblet Squat'},
      {'ad': 'Hack Squat'},
      {'ad': 'Sumo Deadlift'},
      {'ad': 'Glute Ham Raise'},
    ],
    'Omuz': [
      {'ad': 'Military Press (Overhead Press)'},
      {'ad': 'Dumbbell Shoulder Press'},
      {'ad': 'Dumbbell Lateral Raise'},
      {'ad': 'Arnold Press'},
      {'ad': 'Front Raise (Dumbbell/Plate)'},
      {'ad': 'Reverse Fly (Dumbbell/Machine)'},
      {'ad': 'Upright Row'},
      {'ad': 'Shrug (Dumbbell/Barbell)'},
      {'ad': 'Cable Lateral Raise'},
      {'ad': 'Push Press'},
      {'ad': 'Behind Neck Press'},
    ],
    'Biceps': [
      {'ad': 'Barbell Curl'},
      {'ad': 'Hammer Curl'},
      {'ad': 'Preacher Curl'},
      {'ad': 'Concentration Curl'},
      {'ad': 'Cable Curl'},
      {'ad': 'İnkline Dumbbell Curl'},
      {'ad': 'Spider Curl'},
      {'ad': 'Z-Bar Curl (EZ-Bar Curl)'},
      {'ad': 'Reverse Curl (Ters Tutuş)'},
      {'ad': '21s Curl'},
    ],
    'Triceps': [
      {'ad': 'Skull Crusher'},
      {'ad': 'Triceps Pushdown (Rope/Bar)'},
      {'ad': 'Overhead Extension (Dumbbell/Cable)'},
      {'ad': 'Close Grip Bench Press'},
      {'ad': 'Dips (Paralel/Sehpa)'},
      {'ad': 'Kickback (Dumbbell/Kablo)'},
      {'ad': 'Tate Press'},
      {'ad': 'Diamond Push-Up'},
      {'ad': 'JM Press'},
      {'ad': 'Reverse Grip Pushdown'},
    ],
    'Karın': [
      {'ad': 'Crunch'},
      {'ad': 'Hanging Leg Raise'},
      {'ad': 'Russian Twist'},
      {'ad': 'Ab Wheel Rollout'},
      {'ad': 'Plank'},
      {'ad': 'Cable Crunch'},
      {'ad': 'Flutter Kicks'},
      {'ad': 'Woodchopper (Kablo)'},
      {'ad': 'Yatarak Bacak Kaldırma (Leg Raise)'},
      {'ad': 'Bicycle Crunch'},
    ],
    'Kardiyo': [
      {'ad': 'Koşu Bandı (Running)'},
      {'ad': 'Bisiklet (Cycling)'},
      {'ad': 'Kürek Makinesi (Rowing)'},
      {'ad': 'İp Atlama (Jump Rope)'},
      {'ad': 'HIIT'},
      {'ad': 'Merdiven (Stairmaster)'},
      {'ad': 'Eliptik'},
      {'ad': 'Açık Hava Koşusu'},
      {'ad': 'Yüzme (Swimming)'},
      {'ad': 'Burpee'},
    ],
    'Kalistenik': [
      {'ad': 'Barfiks'},
      {'ad': 'Şınav'},
      {'ad': 'Paralel Dips'},
      {'ad': 'Muscle-Up'},
      {'ad': 'Amuda Şınav (Handstand Push-up)'},
      {'ad': 'L-Sit'},
      {'ad': 'Pistol Squat'},
      {'ad': 'Front Lever'},
      {'ad': 'Planche'},
      {'ad': 'Plank'},
      {'ad': 'Archer Push-Ups'},
      {'ad': 'Dragon Flag'},
    ],
  };

  static String bugunAdi() => gunler[DateTime.now().weekday - 1];

  static List<Map<String, dynamic>> filterExercises({
    required String searchQuery,
    required String secilenKasGrubu,
    required String secilenGun,
    required List<String> gunKaslari,
    required bool Function(String ad) isHareketSecili,
  }) {
    final filtered = <Map<String, dynamic>>[];
    final query = searchQuery.trim().toLowerCase();

    if (query.isNotEmpty) {
      kasHareketleri.forEach((kas, list) {
        for (final h in list) {
          if (h['ad'].toString().toLowerCase().contains(query)) {
            filtered.add({...h, 'kas': kas});
          }
        }
      });
      return filtered;
    }

    if (secilenKasGrubu == 'Program') {
      for (final kas in gunKaslari) {
        final list = kasHareketleri[kas] ?? [];
        for (final h in list) {
          final ad = h['ad'] as String;
          if (isHareketSecili(ad)) {
            filtered.add({...h, 'kas': kas});
          }
        }
      }
    } else if (secilenKasGrubu == 'Hepsi') {
      kasHareketleri.forEach((kas, list) {
        filtered.addAll(list.map((h) => {...h, 'kas': kas}));
      });
    } else {
      final list = kasHareketleri[secilenKasGrubu] ?? [];
      filtered.addAll(list.map((h) => {...h, 'kas': secilenKasGrubu}));
    }

    return filtered;
  }

  static String getMuscleGroupForExercise(String exerciseName) {
    for (final entry in kasHareketleri.entries) {
      final kasGrubu = entry.key;
      final list = entry.value;
      for (final item in list) {
        if (item['ad'] == exerciseName) {
          return kasGrubu;
        }
      }
    }
    return 'Diğer';
  }
}
