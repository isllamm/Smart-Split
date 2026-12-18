import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';

/// Signs out the active user session while preserving local Drift data.
class SignOutUseCase implements UseCase<void, NoParams> {
  /// Creates a [SignOutUseCase].
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call(NoParams params) => _repository.signOut();
}
