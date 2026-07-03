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
}
