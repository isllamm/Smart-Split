import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';

/// Input parameters for [SignInUseCase].
final class SignInParams {
  /// Creates [SignInParams].
  const new({required this.email, required this.password});

  /// Account email address.
  final String email;

  /// Account password.
  final String password;
}

/// Validates credentials and signs in via [AuthRepository].
class SignInUseCase implements UseCase<AuthUser, SignInParams> {
  /// Creates a [SignInUseCase].
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<AuthUser>> call(SignInParams params) {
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
    return _repository.signInWithEmail(
      email: trimmedEmail,
      password: params.password,
    );
  }
}
