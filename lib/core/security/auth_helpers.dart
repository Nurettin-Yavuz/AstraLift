import '../services/auth_service.dart';

/// E-posta/şifre ile kayıt olan kullanıcılar için Supabase Auth doğrulaması gerekir.
bool requiresEmailVerification(AuthUser user) {
  // Google ve Apple ile giriş yapanlar zaten doğrulanmış kabul edilir
  return !user.emailVerified;
}

/// Oturum açmış ve e-posta doğrulaması tamamlanmış (gerekliyse) kullanıcı.
bool isFullyAuthenticated(AuthUser? user) {
  if (user == null) return false;
  return !requiresEmailVerification(user);
}
