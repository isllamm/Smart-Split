import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';

/// Input parameters for [AddGroupMemberUseCase].
final class AddGroupMemberParams extends Equatable {
  /// Creates [AddGroupMemberParams].
  const new({required this.groupId, required this.displayName});

  /// Target group ID.
  final String groupId;

  /// New member display name.
  final String displayName;

  @override
  List<Object?> get props => [groupId, displayName];
}

/// Validates and adds a new member to an existing group.
class AddGroupMemberUseCase
    implements UseCase<GroupMember, AddGroupMemberParams> {
  /// Creates an [AddGroupMemberUseCase].
  const new(this._repository);

  final GroupRepository _repository;

  @override
  Future<Result<GroupMember>> call(AddGroupMemberParams params) {
    final trimmed = params.displayName.trim();
    if (trimmed.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Member name cannot be empty.',
            code: 'empty_member_name',
          ),
        ),
      );
    }
    return _repository.addMember(groupId: params.groupId, displayName: trimmed);
  }
}
