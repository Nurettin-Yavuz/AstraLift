import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../utils/app_logger.dart';
import 'database_service.dart';

class AuthUser {
  final String uid;
  final String email;
  final bool emailVerified;
  final String? displayName;
  final String? photoUrl;

  AuthUser({
    required this.uid,
    required this.email,
    required this.emailVerified,
    this.displayName,
    this.photoUrl,
  });

  Future<void> updateDisplayName(String name) async {
    await Supabase.instance.client.auth.updateUser(
      UserAttributes(data: {'displayName': name, 'display_name': name}),
    );
  }

  Future<void> reload() async {
    await Supabase.instance.client.auth.getUser();
  }
}

class UserCredential {
  final AuthUser? user;
  UserCredential({this.user});
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  final DatabaseService _dbService = DatabaseService();


  String _extractDisplayName(User user) {
    final metadata = user.userMetadata;
    final name = metadata?['name'] as String? ??
                 metadata?['full_name'] as String? ??
                 metadata?['displayName'] as String? ??
                 metadata?['display_name'] as String? ??
                 metadata?['given_name'] as String?;
    if (name != null && name.trim().isNotEmpty && name.trim() != 'Sporcu') {
      return name.trim();
    }
    final email = user.email;
    if (email != null && email.contains('@')) {
      final prefix = email.split('@')[0];
      if (prefix.isNotEmpty) {
        return prefix;
      }
    }
    return 'Sporcu';
  }

  // Stream to listen to auth state changes
  Stream<AuthUser?> get authStateChanges {
    return _supabase.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      if (user == null) return null;
      return AuthUser(
        uid: user.id,
        email: user.email ?? '',
        emailVerified: user.emailConfirmedAt != null,
        displayName: _extractDisplayName(user),
        photoUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['photoUrl'],
      );
    });
  }

  // Get current user
  AuthUser? get currentUser {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    return AuthUser(
      uid: user.id,
      email: user.email ?? '',
      emailVerified: user.emailConfirmedAt != null,
      displayName: _extractDisplayName(user),
      photoUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['photoUrl'],
    );
  }

  UserCredential _mapSupabaseResponse(AuthResponse response) {
    final user = response.user;
    if (user == null) return UserCredential(user: null);
    return UserCredential(
      user: AuthUser(
        uid: user.id,
        email: user.email ?? '',
        emailVerified: user.emailConfirmedAt != null,
        displayName: _extractDisplayName(user),
        photoUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['photoUrl'],
      ),
    );
  }

  // Sign in with Email and Password
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      AppLogger.success('AUTH', 'E-posta ile giriş başarılı: $email');
      return _mapSupabaseResponse(response);
    } catch (e, st) {
      AppLogger.error('AUTH', 'E-posta ile giriş hatası', e, st);
      rethrow;
    }
  }

  // Sign up with Email and Password
  Future<UserCredential?> signUpWithEmail(
    String email,
    String password,
    String displayName,
  ) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'displayName': displayName, 'display_name': displayName},
        emailRedirectTo: 'astralift://verify-email',
      );
      AppLogger.success('AUTH', 'Kayıt başarılı: $email ($displayName)');
      return _mapSupabaseResponse(response);
    } catch (e, st) {
      AppLogger.error('AUTH', 'Kayıt hatası', e, st);
      rethrow;
    }
  }

  static bool _googleInitialized = false;

  // Google Sign-In
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        AppLogger.action('AUTH', 'Google OAuth akışı başlatıldı (web)');
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kDebugMode ? 'http://localhost:3000' : null,
        );
        return null; // OAuth redirects, response handled at splash
      } else {
        // Native Google Sign-in flow (google_sign_in v7)
        // GoogleSignIn.instance sadece metot içinde kullanılır — class field olarak
        // atanmaz; iOS'ta platform channel assertion'a yol açar.
        final googleSignIn = GoogleSignIn.instance;
        if (!_googleInitialized) {
          await googleSignIn.initialize(
            clientId: '584698038127-np0msm03hkncskreaa6lha3mp1dilvin.apps.googleusercontent.com',
            serverClientId: '584698038127-ljct49sngo3ip0gd1ktnb12jjsl27pnt.apps.googleusercontent.com',
          );
          _googleInitialized = true;
        }
        final googleUser = await googleSignIn.authenticate();

        final String? idToken = googleUser.authentication.idToken;
        if (idToken == null) {
          throw const AuthException('Google oturum açma başarısız: kimlik belirteci alınamadı.');
        }

        final response = await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
        );

        if (response.user != null) {
          final profileExists = await _dbService.getUserProfile(response.user!.id);
          if (profileExists == null) {
            final profile = UserProfile(
              uid: response.user!.id,
              email: response.user!.email ?? '',
              displayName: _extractDisplayName(response.user!),
              isProfileCompleted: false,
              joinedAt: DateTime.now(),
              loginProvider: 'google',
              isEmailVerified: true,
              photoUrl: response.user!.userMetadata?['avatar_url'],
            );
            await _dbService.saveUserProfile(profile);
          }
        }
        AppLogger.success('AUTH', 'Google ile giriş başarılı');
        return _mapSupabaseResponse(response);
      }
    } on GoogleSignInException catch (e, st) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        AppLogger.info('AUTH', 'Google giriş kullanıcı tarafından iptal edildi');
        return null;
      }
      AppLogger.error('AUTH', 'Google giriş hatası', e, st);
      rethrow;
    } catch (e, st) {
      AppLogger.error('AUTH', 'Google giriş hatası', e, st);
      rethrow;
    }
  }

  // Apple Sign-In
  Future<UserCredential?> signInWithApple() async {
    try {
      if (kIsWeb) {
        AppLogger.action('AUTH', 'Apple OAuth akışı başlatıldı (web)');
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.apple,
          redirectTo: kDebugMode ? 'http://localhost:3000' : null,
        );
        return null; // OAuth redirects, response handled at splash
      } else {
        final appleCredential = await SignInWithApple.getAppleIDCredential(
          scopes: [
            AppleIDAuthorizationScopes.email,
            AppleIDAuthorizationScopes.fullName,
          ],
        );

        final identityToken = appleCredential.identityToken;
        if (identityToken == null || identityToken.isEmpty) {
          throw const AuthException('Apple kimlik belirteci alınamadı.');
        }

        final response = await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.apple,
          idToken: identityToken,
        );

        if (response.user != null) {
          final profileExists = await _dbService.getUserProfile(response.user!.id);
          if (profileExists == null) {
            final profile = UserProfile(
              uid: response.user!.id,
              email: response.user!.email ?? '',
              displayName: _extractDisplayName(response.user!),
              isProfileCompleted: false,
              joinedAt: DateTime.now(),
              loginProvider: 'apple',
              isEmailVerified: true,
            );
            await _dbService.saveUserProfile(profile);
          }
        }
        AppLogger.success('AUTH', 'Apple ile giriş başarılı');
        return _mapSupabaseResponse(response);
      }
    } on SignInWithAppleAuthorizationException catch (e, st) {
      if (e.code == AuthorizationErrorCode.canceled) {
        AppLogger.info('AUTH', 'Apple giriş kullanıcı tarafından iptal edildi');
        return null;
      }
      AppLogger.error('AUTH', 'Apple giriş hatası', e, st);
      rethrow;
    } catch (e, st) {
      AppLogger.error('AUTH', 'Apple giriş hatası', e, st);
      rethrow;
    }
  }

  // Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: 'astralift://reset-password',
      );
      AppLogger.success('AUTH', 'Şifre sıfırlama e-postası gönderildi: $email');
    } catch (e, st) {
      AppLogger.error('AUTH', 'Şifre sıfırlama hatası', e, st);
      rethrow;
    }
  }

  // Send Email Verification (Resend verification OTP)
  Future<void> sendEmailVerification() async {
    try {
      final email = _supabase.auth.currentUser?.email;
      if (email != null) {
        await _supabase.auth.resend(
          type: OtpType.signup,
          email: email,
          emailRedirectTo: 'astralift://verify-email',
        );
        AppLogger.success('AUTH', 'Doğrulama e-postası yeniden gönderildi: $email');
      }
    } catch (e, st) {
      AppLogger.error('AUTH', 'E-posta doğrulama gönderim hatası', e, st);
      rethrow;
    }
  }

  // Returns true if the current user signed in via Google
  bool get _isGoogleUser {
    final providers = _supabase.auth.currentUser?.appMetadata['provider'];
    return providers == 'google';
  }

  // Sign out
  Future<void> signOut() async {
    try {
      AppLogger.action('AUTH', 'Çıkış yapılıyor...');
      // Google oturumu yalnızca Google ile giriş yapıldıysa kapatılır
      if (!kIsWeb && _isGoogleUser) {
        await GoogleSignIn.instance.signOut().catchError((_) {});
      }
      await _supabase.auth.signOut();
      AppLogger.success('AUTH', 'Çıkış başarılı');
    } catch (e, st) {
      AppLogger.error('AUTH', 'Çıkış hatası', e, st);
    }
  }
}
