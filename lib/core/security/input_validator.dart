class InputValidator {
  static final _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  static final _displayNameRegex = RegExp(r'^[\p{L}\p{N}\s.\-]+$', unicode: true);

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'E-posta adresi gerekli.';
    }
    final email = value.trim();
    if (!_emailRegex.hasMatch(email)) {
      return 'Geçerli bir e-posta girin.';
    }
    return null;
  }

  static String? validatePassword(String? value, {bool forSignUp = false}) {
    if (value == null || value.isEmpty) {
      return 'Şifre gerekli.';
    }
    if (value.length < 8) {
      return 'Şifre en az 8 karakter olmalıdır.';
    }
    if (forSignUp) {
      if (!RegExp(r'[A-Za-z]').hasMatch(value)) {
        return 'Şifre en az bir harf içermelidir.';
      }
      if (!RegExp(r'[0-9]').hasMatch(value)) {
        return 'Şifre en az bir rakam içermelidir.';
      }
    }
    return null;
  }

  static String? validateDisplayName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'İsim gerekli.';
    }
    final name = sanitizeDisplayName(value);
    if (name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).length < 2) {
      return 'Lütfen en az adınızı ve soyadınızı girin.';
    }
    if (name.length > 60) {
      return 'İsim en fazla 60 karakter olabilir.';
    }
    if (!_displayNameRegex.hasMatch(name)) {
      return 'İsim yalnızca harf, rakam, boşluk ve tire içerebilir.';
    }
    return null;
  }

  static String sanitizeDisplayName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static String sanitizeExerciseName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  static double clampWeight(double kilo) => kilo.clamp(0, 500);

  static int clampReps(int tekrar) => tekrar.clamp(1, 100);

  static double clampBodyWeight(double kilo) => kilo.clamp(30, 350);

  static double clampHeight(double boy) => boy.clamp(100, 250);

  static String? validateWeightRealistic({
    required double setKilo,
    required double userKilo,
    double? previousPR,
    required String exerciseName,
    required int tekrar,
  }) {
    final nameLower = exerciseName.toLowerCase();
    
    // 1. Vücut ağırlığı baz çarpanı (1-3 tekrar için en yüksek limit)
    double baseMultiplier = 3.0; // Varsayılan en fazla 3 katı
    if (nameLower.contains('bench') || nameLower.contains('chest') || nameLower.contains('göğüs') || nameLower.contains('itme')) {
      baseMultiplier = 2.4; // 80kg sporcu -> 1-3 tekrar için maks 192kg bench
    } else if (nameLower.contains('deadlift')) {
      baseMultiplier = 3.5; // 80kg sporcu -> 1-3 tekrar için maks 280kg deadlift
    } else if (nameLower.contains('squat') || nameLower.contains('bacak') || nameLower.contains('leg') || nameLower.contains('press')) {
      baseMultiplier = 4.0; // Leg press ve squat için
    } else if (nameLower.contains('shoulder') || nameLower.contains('omuz') || nameLower.contains('military')) {
      baseMultiplier = 1.7; // 80kg sporcu -> 1-3 tekrar için maks 136kg overhead press
    } else if (nameLower.contains('curl') || nameLower.contains('pazu') || nameLower.contains('bicep')) {
      baseMultiplier = 1.0; // 80kg sporcu -> 1-3 tekrar için maks 80kg bicep curl
    } else if (nameLower.contains('tricep') || nameLower.contains('arkakol') || nameLower.contains('pushdown') || nameLower.contains('extension')) {
      baseMultiplier = 1.0;
    }

    // Tekrar sayısına göre gücün fizyolojik düşüş çarpanı (Egzersiz Bilimi İlişkisi)
    double repFactor = 1.0;
    if (tekrar >= 4 && tekrar <= 6) {
      repFactor = 0.85; // 4-6 tekrarda güç kapasitesi yaklaşık %85'e düşer
    } else if (tekrar >= 7 && tekrar <= 10) {
      repFactor = 0.72; // 7-10 tekrarda güç kapasitesi yaklaşık %72'ye düşer
    } else if (tekrar >= 11 && tekrar <= 15) {
      repFactor = 0.60; // 11-15 tekrarda güç kapasitesi yaklaşık %60'a düşer
    } else if (tekrar > 15) {
      repFactor = 0.45; // 15 tekrardan sonrasında kapasite en fazla %45'tir
    }

    final finalMultiplier = baseMultiplier * repFactor;
    final maxAllowedByBodyWeight = userKilo * finalMultiplier;
    
    if (setKilo > maxAllowedByBodyWeight) {
      return 'Girdiğiniz ağırlık (${setKilo.toStringAsFixed(1)} kg) ve tekrar sayısı ($tekrar), vücut ağırlığınıza (${userKilo.toStringAsFixed(1)} kg) göre bu egzersiz için gerçekçi görünmüyor. Lütfen kontrol edin.';
    }

    // 2. Ani rekor artış kontrolü
    if (previousPR != null && previousPR > 0) {
      final allowedIncrease = (previousPR * 0.20).clamp(15.0, 45.0); // En fazla %20 artış veya en az 15 kg artış (maksimum 45 kg limit)
      final maxAllowedByPR = previousPR + allowedIncrease;
      if (setKilo > maxAllowedByPR) {
        return 'Girdiğiniz ağırlık (${setKilo.toStringAsFixed(1)} kg), önceki rekorunuza (${previousPR.toStringAsFixed(1)} kg) göre aşırı ani bir artış gösteriyor. En fazla ${(maxAllowedByPR).toStringAsFixed(1)} kg girebilirsiniz.';
      }
    }
    
    return null;
  }
}
