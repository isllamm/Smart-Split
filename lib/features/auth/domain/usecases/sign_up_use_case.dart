import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';

/// Input parameters for [SignUpUseCase].
final class SignUpParams {
  /// Creates [SignUpParams].
  const new({required this.email, required this.password, this.displayName});

  /// Account email address.
  final String email;

  /// Account password.
  final String password;

  /// Optional profile display name.
  final String? displayName;
}

/// Validates registration fields and creates a cloud account.
class SignUpUseCase implements UseCase<AuthUser, SignUpParams> {
  /// Creates a [SignUpUseCase].
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AuthUser>> call(SignUpParams params) {
    final trimmedEmail = params.email.trim();
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      return Future<Result<AuthUser>>.syncValue(
        const Err(
          ValidationFailure(
            'Enter a valid email address.',
            code: 'invalid_email',
          ),
        ),
      );
    }
    if (params.password.length < 6) {
      return Future<Result<AuthUser>>.syncValue(
        const Err(
          ValidationFailure(
            'Password must be at least 6 characters.',
            code: 'weak_password',
          ),
        ),
      );
    }
    final cleanedName = params.displayName?.trim();
    return _repository.signUpWithEmail(
      email: trimmedEmail,
      password: params.password,
      displayName: cleanedName == null || cleanedName.isEmpty
          ? null
          : cleanedName,
    );
  }
}
