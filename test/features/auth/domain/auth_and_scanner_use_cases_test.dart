import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_up_use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/parse_receipt_use_case.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockReceiptScannerRepository extends Mock
    implements ReceiptScannerRepository;

void main() {
  group('Auth validation use cases', () {
    late _MockAuthRepository repo;

    setUp(() {
      repo = _MockAuthRepository();
    });

    test('SignInUseCase rejects invalid email and short password', () async {
      final uc = SignInUseCase(repo);
      final badEmail = await uc(
        const SignInParams(email: 'invalid', password: 'password123'),
      );
      expect(badEmail, isA<Err<AuthUser>>());

      final badPass = await uc(
        const SignInParams(email: 'a@b.com', password: '123'),
      );
      expect(badPass, isA<Err<AuthUser>>());
      verifyNever(
        () => repo.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      );
    });

    test(
      'SignUpUseCase rejects invalid inputs and trims display name',
      () async {
        final uc = SignUpUseCase(repo);
        expect(
          await uc(const SignUpParams(email: '', password: 'password123')),
          isA<Err<AuthUser>>(),
        );
        expect(
          await uc(const SignUpParams(email: 'a@b.com', password: '12')),
          isA<Err<AuthUser>>(),
        );

        const created = AuthUser(
          id: 'u1',
          isGuest: false,
          email: 'a@b.com',
          displayName: 'Islam',
        );
        when(
          () => repo.signUpWithEmail(
            email: 'a@b.com',
            password: 'password123',
            displayName: 'Islam',
          ),
        ).thenAnswer((_) async => const Success(created));

        final ok = await uc(
          const SignUpParams(
            email: '  a@b.com ',
            password: 'password123',
            displayName: '  Islam  ',
          ),
        );
        expect(ok, const Success(created));
      },
    );
  });

  group('ParseReceiptUseCase validation', () {
    late _MockReceiptScannerRepository repo;

    setUp(() {
      repo = _MockReceiptScannerRepository();
    });

    test(
      'rejects empty bytes, unsupported MIME, and oversized payload',
      () async {
        final uc = ParseReceiptUseCase(repo);

        final empty = await uc(
          ParseReceiptParams(
            imageBytes: Uint8List(0),
            mimeType: 'image/jpeg',
            defaultCurrency: CurrencyCode.egp,
          ),
        );
        expect(empty, isA<Err<Object?>>());
        expect((empty as Err<Object?>).failure, isA<ValidationFailure>());

        final badMime = await uc(
          ParseReceiptParams(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mimeType: 'application/pdf',
            defaultCurrency: CurrencyCode.egp,
          ),
        );
        expect(badMime, isA<Err<Object?>>());

        final tooBig = await uc(
          ParseReceiptParams(
            imageBytes: Uint8List(5 * 1024 * 1024 + 1),
            mimeType: 'image/png',
            defaultCurrency: CurrencyCode.egp,
          ),
        );
        expect(tooBig, isA<Err<Object?>>());
      },
    );
  });
}
