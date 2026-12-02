import 'package:flutter/material.dart';
import '../../features/auth/e_posta_dogrulama_ekrani.dart';
import '../../features/auth/giris_ekrani.dart';
import '../../core/services/auth_service.dart';
import '../../core/utils/app_logger.dart';
import 'auth_helpers.dart';

/// Korunan ekranları sarmalar; oturum yoksa girişe, e-posta doğrulanmamışsa
/// doğrulama ekranına yönlendirir.
class AuthGuard extends StatefulWidget {
  final Widget child;

  const AuthGuard({super.key, required this.child});

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  late final Stream<AuthUser?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = AuthService().authStateChanges;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<AuthUser?>(
      stream: _authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            ),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          AppLogger.nav('AuthGuard', 'Oturum yok -> GirisEkrani');
          return const GirisEkrani();
        }

        if (requiresEmailVerification(user)) {
          AppLogger.nav('AuthGuard', 'E-posta doğrulanmadı -> EPostaDogrulama');
          return EPostaDogrulamaEkrani(
            email: user.email,
          );
        }

        return widget.child;
      },
    );
  }
}
