import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';

/// Watches all active groups reactively from local storage.
final class WatchGroupsUseCase {
  /// Creates a [WatchGroupsUseCase].
  const new(this._repository);

  final GroupRepository _repository;

  /// Returns a reactive stream of active [Group] lists.
  Stream<List<Group>> call() => _repository.watchGroups();
}
