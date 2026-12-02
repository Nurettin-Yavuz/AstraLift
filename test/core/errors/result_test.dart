import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:astralift/core/errors/result.dart';

void main() {
  group('Result', () {
    test('Success exposes value, isSuccess, valueOrNull, failureOrNull', () {
      const Result<int> result = Success<int>(42);

      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);
    });

    test('Failure exposes AppFailure, isFailure, valueOrNull, failureOrNull', () {
      const failure = NetworkFailure('Baglanti hatasi');
      const Result<int> result = Failure<int>(failure);

      expect(result.isSuccess, isFalse);
      expect(result.isFailure, isTrue);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, same(failure));
    });

    test('when branches accurately on Success and Failure', () {
      const Result<String> ok = Success<String>('tamam');
      const Result<String> err = Failure<String>(
        ValidationFailure('Gecersiz deger'),
      );

      final okText = ok.when(
        success: (value) => 'ok:$value',
        failure: (failure) => 'err:${failure.message}',
      );
      final errText = err.when(
        success: (value) => 'ok:$value',
        failure: (failure) => 'err:${failure.message}',
      );

      expect(okText, 'ok:tamam');
      expect(errText, 'err:Gecersiz deger');
    });

    test('fold transforms Failure first and Success second', () {
      const Result<int> ok = Success<int>(10);
      const Result<int> err = Failure<int>(UnknownFailure('Bilinmeyen hata'));

      final okValue = ok.fold(
        (failure) => -1,
        (value) => value * 2,
      );
      final errValue = err.fold(
        (failure) => -1,
        (value) => value * 2,
      );

      expect(okValue, 20);
      expect(errValue, -1);
    });
  });

  group('AppFailure.fromException', () {
    test('returns same instance if error is already AppFailure', () {
      const original = AuthFailure('Yetkisiz');
      final mapped = AppFailure.fromException(original);

      expect(mapped, same(original));
    });

    test('maps SocketException to NetworkFailure without leaking raw details', () {
      const rawError = SocketException(
        'Failed host lookup: db.internal.local (OS Error: nodename nor servname)',
      );

      final failure = AppFailure.fromException(rawError);

      expect(failure, isA<NetworkFailure>());
      expect(failure.cause, same(rawError));
      expect(failure.message, isNotEmpty);
      expect(failure.message, isNot(contains('SocketException')));
      expect(failure.message, isNot(contains('db.internal.local')));
      expect(failure.message, isNot(contains('OS Error')));
    });

    test('maps TimeoutException to NetworkFailure without leaking raw details', () {
      final rawError = TimeoutException(
        'Future not completed at rpc_endpoint:5432',
        const Duration(seconds: 30),
      );

      final failure = AppFailure.fromException(rawError);

      expect(failure, isA<NetworkFailure>());
      expect(failure.cause, same(rawError));
      expect(failure.message, isNot(contains('TimeoutException')));
      expect(failure.message, isNot(contains('rpc_endpoint')));
      expect(failure.message, isNot(contains('5432')));
    });

    test('maps FormatException to ValidationFailure without leaking raw details', () {
      const rawError = FormatException(
        'Unexpected character at offset 12 in JSON payload {"token":"secret"}',
      );

      final failure = AppFailure.fromException(rawError);

      expect(failure, isA<ValidationFailure>());
      expect(failure.cause, same(rawError));
      expect(failure.message, isNot(contains('FormatException')));
      expect(failure.message, isNot(contains('Unexpected character')));
      expect(failure.message, isNot(contains('secret')));
    });

    test('maps ArgumentError safely when message is unsafe or safe', () {
      final unsafeArg = ArgumentError(
        'Exception in Stack frame #0: sql_table_users',
      );
      final unsafeFailure = AppFailure.fromException(unsafeArg);

      expect(unsafeFailure, isA<ValidationFailure>());
      expect(unsafeFailure.message, isNot(contains('Exception')));
      expect(unsafeFailure.message, isNot(contains('Stack')));
      expect(unsafeFailure.message, isNot(contains('sql_table_users')));

      final safeArg = ArgumentError('Girilen kilo degeri aralik disinda.');
      final safeFailure = AppFailure.fromException(safeArg);

      expect(safeFailure, isA<ValidationFailure>());
      expect(safeFailure.message, 'Girilen kilo degeri aralik disinda.');
    });

    test('maps AuthException variants to AuthFailure without leaking raw details', () {
      const invalidLogin = AuthException('Invalid login credentials');
      const unconfirmed = AuthException('Email not confirmed');
      const duplicate = AuthException('User already registered');
      const weakPassword = AuthException('Password should be at least 6 chars');
      const rateLimited = AuthException('over_email_send_rate_limit');
      const expiredToken = AuthException('JWT expired for user_id=99');
      const unknownAuth = AuthException(
        'GoTrue internal panic: sqlstate 500 stacktrace',
      );

      expect(AppFailure.fromException(invalidLogin), isA<AuthFailure>());
      expect(
        AppFailure.fromException(invalidLogin).message,
        'E-posta adresi veya şifre hatalı.',
      );

      expect(AppFailure.fromException(unconfirmed), isA<AuthFailure>());
      expect(AppFailure.fromException(duplicate), isA<AuthFailure>());
      expect(AppFailure.fromException(weakPassword), isA<AuthFailure>());
      expect(AppFailure.fromException(rateLimited), isA<AuthFailure>());
      expect(AppFailure.fromException(expiredToken), isA<AuthFailure>());

      final unknownMapped = AppFailure.fromException(unknownAuth);
      expect(unknownMapped, isA<AuthFailure>());
      expect(unknownMapped.message, isNot(contains('GoTrue')));
      expect(unknownMapped.message, isNot(contains('sqlstate')));
      expect(unknownMapped.message, isNot(contains('500')));
      expect(unknownMapped.message, isNot(contains('stacktrace')));
    });

    test('maps Apple and Google sign-in exceptions to clean AuthFailure', () {
      final appleError = Exception(
        'SignInWithAppleAuthorizationException(AuthorizationErrorCode.unknown, com.apple.AuthenticationServices.AuthorizationError error 1000.)',
      );
      final googleError = Exception(
        'GoogleSignInException(code GoogleSignInExceptionCode.interrupted)',
      );

      final mappedApple = AppFailure.fromException(appleError);
      expect(mappedApple, isA<AuthFailure>());
      expect(mappedApple.message, contains('Apple ile giriş'));
      expect(mappedApple.message, isNot(contains('1000')));

      final mappedGoogle = AppFailure.fromException(googleError);
      expect(mappedGoogle, isA<AuthFailure>());
      expect(mappedGoogle.message, contains('Google ile giriş'));
      expect(mappedGoogle.message, isNot(contains('GoogleSignInException')));
    });

    test('maps PostgrestException variants without leaking schema or SQL details', () {
      const duplicateRow = PostgrestException(
        message: 'duplicate key value violates unique constraint "users_email_key"',
        code: '23505',
      );
      const rlsDenied = PostgrestException(
        message: 'new row violates row-level security policy for table "workouts"',
        code: '42501',
      );
      const connectionIssue = PostgrestException(
        message: 'upstream connection timeout on postgres-primary:5432',
        code: '08006',
      );
      const server500 = PostgrestException(
        message: 'column "internal_secret" of relation "profiles" does not exist',
        code: '42703',
      );

      final dupFailure = AppFailure.fromException(duplicateRow);
      expect(dupFailure, isA<ValidationFailure>());
      expect(dupFailure.message, isNot(contains('users_email_key')));

      final rlsFailure = AppFailure.fromException(rlsDenied);
      expect(rlsFailure, isA<AuthFailure>());
      expect(rlsFailure.message, isNot(contains('row-level security')));
      expect(rlsFailure.message, isNot(contains('workouts')));

      final connFailure = AppFailure.fromException(connectionIssue);
      expect(connFailure, isA<NetworkFailure>());
      expect(connFailure.message, isNot(contains('postgres-primary')));

      final unknownPgFailure = AppFailure.fromException(server500);
      expect(unknownPgFailure, isA<UnknownFailure>());
      expect(unknownPgFailure.message, isNot(contains('internal_secret')));
      expect(unknownPgFailure.message, isNot(contains('profiles')));
      expect(unknownPgFailure.message, isNot(contains('42703')));
    });

    test('maps unknown exceptions to UnknownFailure without leaking raw details', () {
      final rawError = StateError(
        'HTTP 500 Internal Server Error at /api/v1/workouts (stack #12)',
      );

      final failure = AppFailure.fromException(rawError);

      expect(failure, isA<UnknownFailure>());
      expect(failure.cause, same(rawError));
      expect(failure.message, isNotEmpty);
      expect(failure.message, isNot(contains('500')));
      expect(failure.message, isNot(contains('/api/v1/workouts')));
      expect(failure.message, isNot(contains('StateError')));
      expect(failure.message, isNot(contains('stack')));
    });
  });
}
