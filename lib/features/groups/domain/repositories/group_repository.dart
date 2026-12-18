import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

/// Domain repository contract for managing groups and their members.
abstract interface class GroupRepository {
  /// Watches all active groups with their active members.
  Stream<List<Group>> watchGroups();

  /// Watches a single active group by [groupId], emitting `null` if deleted or
  /// not found.
  Stream<Group?> watchGroupById(String groupId);

  /// Creates a new group with a current-user member and [otherMemberNames].
  Future<Result<Group>> createGroup({
    required String name,
    required CurrencyCode currency,
    required String currentUserName,
    required List<String> otherMemberNames,
  });

  /// Adds a new member named [displayName] to [groupId].
  Future<Result<GroupMember>> addMember({
    required String groupId,
    required String displayName,
  });

  /// Soft-deletes a group and enqueues its deletion in `sync_outbox`.
  Future<Result<void>> softDeleteGroup(String groupId);
}
