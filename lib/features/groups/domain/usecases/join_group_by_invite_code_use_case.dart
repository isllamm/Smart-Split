import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Parameters for [JoinGroupByInviteCodeUseCase].
final class JoinGroupParams {
  /// Creates [JoinGroupParams].
  const new({required this.inviteCode, this.displayName});

  /// Group invite code (e.g. `SPLIT-AB12`).
  final String inviteCode;

  /// Optional display name shown when added to a remote group.
  final String? displayName;
}

/// Resolves an invite code deep link (`smartsplit://join/:inviteCode`) into a
/// joined group ID using Supabase RPC + delta pull (or local Drift lookup).
class JoinGroupByInviteCodeUseCase implements UseCase<String, JoinGroupParams> {
  /// Creates a [JoinGroupByInviteCodeUseCase].
  const new(this._syncRepository);

  final SyncRepository _syncRepository;

  @override
  Future<Result<String>> call(JoinGroupParams params) {
    return _syncRepository.joinGroupByInviteCode(
      inviteCode: params.inviteCode,
      displayName: params.displayName,
    );
  }
}
