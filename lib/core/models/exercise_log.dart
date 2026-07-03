class WorkoutSet {
  final int setNo;
  final double kilo;
  final int tekrar;

  WorkoutSet({
    required this.setNo,
    required this.kilo,
    required this.tekrar,
  });

  Map<String, dynamic> toMap() {
    return {
      'setNo': setNo,
      'kilo': kilo,
      'tekrar': tekrar,
    };
  }

  factory WorkoutSet.fromMap(Map<String, dynamic> map) {
    return WorkoutSet(
      setNo: map['setNo'] as int? ?? 1,
      kilo: (map['kilo'] as num?)?.toDouble() ?? 0.0,
      tekrar: map['tekrar'] as int? ?? 0,
    );
  }
}

class ExerciseLog {
  final String id;
  final String hareketAdi;
  final DateTime tarih;
  final List<WorkoutSet> setler;

  ExerciseLog({
    required this.id,
    required this.hareketAdi,
    required this.tarih,
    required this.setler,
  });

  Map<String, dynamic> toMap() {
    return {
      'hareket_adi': hareketAdi,
      'tarih': tarih.toIso8601String(),
      'setler': setler.map((s) => s.toMap()).toList(),
    };
  }

  factory ExerciseLog.fromMap(Map<String, dynamic> map, String docId) {
    final setlerRaw = map['setler'] as List? ?? [];
    final setlerParsed = setlerRaw
        .map((s) => WorkoutSet.fromMap(Map<String, dynamic>.from(s)))
        .toList();

    DateTime parseDate(dynamic val) {
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return ExerciseLog(
      id: docId,
      hareketAdi: map['hareket_adi'] ?? map['hareketAdi'] ?? '',
      tarih: parseDate(map['tarih']),
      setler: setlerParsed,
    );
  }
}
