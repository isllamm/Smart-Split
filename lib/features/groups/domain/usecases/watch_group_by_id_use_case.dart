import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';

/// Watches a single active group by its identifier.
final class WatchGroupByIdUseCase {
  /// Creates a [WatchGroupByIdUseCase].
  const new(this._repository);

  final GroupRepository _repository;

  /// Returns a reactive stream emitting the [Group] or `null` if unavailable.
  Stream<Group?> call(String groupId) => _repository.watchGroupById(groupId);
}
