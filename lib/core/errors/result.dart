import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Asenkron ve iş mantığı işlemleri için tip güvenli sonuç zarfı.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  /// İşlem başarılıysa değeri, başarısızsa `null` döndürür.
  T? get valueOrNull => switch (this) {
    Success<T>(value: final v) => v,
    Failure<T>() => null,
  };

  /// İşlem başarısızsa hatayı, başarılıysa `null` döndürür.
  AppFailure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Failure<T>(failure: final f) => f,
  };

  /// Sonucu dallandırarak yeni bir değere dönüştürür.
  R when<R>({
    required R Function(T value) success,
    required R Function(AppFailure failure) failure,
  }) => switch (this) {
    Success<T>(value: final v) => success(v),
    Failure<T>(failure: final f) => failure(f),
  };

  /// Fonksiyonel tarzda (önce hata, sonra başarı) dönüştürme yapar.
  R fold<R>(
    R Function(AppFailure failure) onFailure,
    R Function(T value) onSuccess,
  ) => switch (this) {
    Success<T>(value: final v) => onSuccess(v),
    Failure<T>(failure: final f) => onFailure(f),
  };
}

/// Başarılı işlem sonucu.
final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

/// Başarısız işlem sonucu.
final class Failure<T> extends Result<T> {
  const Failure(this.failure);

  final AppFailure failure;
}

/// Uygulama genelinde kullanıcı dostu Türkçe hata hiyerarşisi.
sealed class AppFailure {
  const AppFailure(this.message, {this.cause});

  /// Kullanıcıya güvenle gösterilebilecek Türkçe hata mesajı.
  final String message;

  /// Yalnızca loglama amaçlı orijinal hata nesnesi.
  final Object? cause;

  /// Ham istisnaları kullanıcıya teknik detay sızdırmadan [AppFailure]'a dönüştürür.
  factory AppFailure.fromException(Object error) {
    if (error is AppFailure) {
      return error;
    }

    if (error is SocketException || error is TimeoutException) {
      return NetworkFailure(
        'İnternet bağlantısı kurulamadı. Lütfen bağlantınızı kontrol edip tekrar deneyin.',
        cause: error,
      );
    }

    if (error is AuthException) {
      return AuthFailure(_mapAuthMessage(error.message), cause: error);
    }

    if (error is StorageException) {
      return StorageFailure(
        'Dosya işlemi sırasında bir sorun oluştu. Lütfen tekrar deneyin.',
        cause: error,
      );
    }

    if (error is PostgrestException) {
      return _mapPostgrestFailure(error);
    }

    if (error is FormatException) {
      return ValidationFailure(
        'Girilen veri formatı geçersiz. Lütfen bilgilerinizi kontrol edin.',
        cause: error,
      );
    }

    if (error is ArgumentError) {
      final raw = error.message?.toString().trim();
      final isSafeMessage = raw != null &&
          raw.isNotEmpty &&
          raw.length <= 160 &&
          !raw.contains('Exception') &&
          !raw.contains('Error') &&
          !raw.contains('Stack');
      return ValidationFailure(
        isSafeMessage
            ? raw
            : 'Girilen bilgiler geçersiz. Lütfen kontrol edip tekrar deneyin.',
        cause: error,
      );
    }

    final lower = error.toString().toLowerCase();
    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('clientexception') ||
        lower.contains('timed out') ||
        lower.contains('network')) {
      return NetworkFailure(
        'İnternet bağlantısı kurulamadı. Lütfen bağlantınızı kontrol edip tekrar deneyin.',
        cause: error,
      );
    }

    if (lower.contains('signinwithappleauthorizationexception') ||
        lower.contains('com.apple.authenticationservices.authorizationerror')) {
      return AuthFailure(
        'Apple ile giriş bu cihazda veya simülatörde tamamlanamadı. Lütfen iCloud hesabınızı kontrol edin veya e-posta ile giriş yapın.',
        cause: error,
      );
    }

    if (lower.contains('googlesigninexception')) {
      return AuthFailure(
        'Google ile giriş tamamlanamadı. Lütfen tekrar deneyin.',
        cause: error,
      );
    }

    if (lower.contains('jwt') ||
        lower.contains('unauthorized') ||
        lower.contains('session') ||
        lower.contains('invalid login')) {
      return AuthFailure(
        'Oturumunuzun süresi doldu veya yetkiniz geçersiz. Lütfen tekrar giriş yapın.',
        cause: error,
      );
    }

    return UnknownFailure(
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      cause: error,
    );
  }

  static String _mapAuthMessage(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'E-posta adresi veya şifre hatalı.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Lütfen önce e-posta adresinizi doğrulayın.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return 'Bu e-posta adresi zaten kayıtlı.';
    }
    if (lower.contains('password')) {
      return 'Şifre güvenlik gereksinimlerini karşılamıyor.';
    }
    if (lower.contains('rate limit') ||
        lower.contains('too many requests') ||
        lower.contains('over_email_send_rate_limit')) {
      return 'Çok fazla deneme yaptınız. Lütfen biraz bekleyip tekrar deneyin.';
    }
    if (lower.contains('session') ||
        lower.contains('jwt') ||
        lower.contains('token')) {
      return 'Oturumunuzun süresi doldu. Lütfen tekrar giriş yapın.';
    }
    return 'Kimlik doğrulama işlemi tamamlanamadı. Lütfen tekrar deneyin.';
  }

  static AppFailure _mapPostgrestFailure(PostgrestException error) {
    final code = error.code ?? '';
    final lower = error.message.toLowerCase();

    if (code == '23505') {
      return ValidationFailure('Bu kayıt zaten mevcut.', cause: error);
    }
    if (code == '42501' ||
        lower.contains('permission denied') ||
        lower.contains('row-level security')) {
      return AuthFailure(
        'Bu işlem için yetkiniz bulunmuyor.',
        cause: error,
      );
    }
    if (lower.contains('timeout') || lower.contains('connection')) {
      return NetworkFailure(
        'Sunucuya ulaşılamadı. Lütfen bağlantınızı kontrol edip tekrar deneyin.',
        cause: error,
      );
    }
    return UnknownFailure(
      'Veri işlemi tamamlanamadı. Lütfen tekrar deneyin.',
      cause: error,
    );
  }

  @override
  String toString() => '$runtimeType: $message';
}

/// Ağ ve bağlantı hataları.
final class NetworkFailure extends AppFailure {
  const NetworkFailure(
    super.message, {
    super.cause,
  });
}

/// Kimlik doğrulama ve yetkilendirme hataları.
final class AuthFailure extends AppFailure {
  const AuthFailure(
    super.message, {
    super.cause,
  });
}

/// Doğrulama ve geçersiz girdi hataları.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(
    super.message, {
    super.cause,
  });
}

/// Depolama ve dosya okuma/yazma hataları.
final class StorageFailure extends AppFailure {
  const StorageFailure(
    super.message, {
    super.cause,
  });
}

/// Sınıflandırılamayan beklenmeyen hatalar.
final class UnknownFailure extends AppFailure {
  const UnknownFailure(
    super.message, {
    super.cause,
  });
}
