import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';

/// Input parameters for [LinkGuestDataUseCase].
final class LinkGuestDataParams {
  /// Creates [LinkGuestDataParams].
  const new({required this.userId, this.displayName});

  /// Authenticated Supabase user UUID.
  final String userId;

  /// Optional display name propagated to current-user group member rows.
  final String? displayName;
}

/// Migrates offline guest groups and member rows to an authenticated user.
class LinkGuestDataUseCase implements UseCase<int, LinkGuestDataParams> {
  /// Creates a [LinkGuestDataUseCase].
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<int>> call(LinkGuestDataParams params) {
    return _repository.linkGuestDataToUser(
      userId: params.userId,
      displayName: params.displayName,
    );
  }
}
