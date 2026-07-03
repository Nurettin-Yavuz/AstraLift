import 'package:flutter/material.dart';
import '../../features/auth/e_posta_dogrulama_ekrani.dart';
import '../../features/auth/giris_ekrani.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/app_logger.dart';
import 'auth_helpers.dart';

/// Korunan ekranları sarmalar; oturum yoksa girişe, e-posta doğrulanmamışsa
/// doğrulama ekranına yönlendirir.
class AuthGuard extends StatelessWidget {
  final Widget child;

  const AuthGuard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthUser?>(
      stream: AuthService().authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D0D1A),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF42A5F5)),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          AppLogger.nav('AuthGuard', 'Oturum yok → GirisEkrani');
          return const GirisEkrani();
        }

        if (requiresEmailVerification(user)) {
          AppLogger.nav('AuthGuard', 'E-posta doğrulanmadı → EPostaDogrulama');
          return EPostaDogrulamaEkrani(
            email: user.email,
          );
        }

        return child;
      },
    );
  }
}
