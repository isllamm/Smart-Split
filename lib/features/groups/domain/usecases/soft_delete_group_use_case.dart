import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';

/// Soft-deletes a group and queues its deletion for sync.
class SoftDeleteGroupUseCase implements UseCase<void, String> {
  /// Creates a [SoftDeleteGroupUseCase].
  const new(this._repository);

  final GroupRepository _repository;

  @override
  Future<Result<void>> call(String groupId) =>
      _repository.softDeleteGroup(groupId);
}
