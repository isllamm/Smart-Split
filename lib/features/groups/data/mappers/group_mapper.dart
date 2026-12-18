import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/sync_status.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

/// Maps Drift group & member rows to domain entities and JSON outbox payloads.
abstract final class GroupMapper {
  /// Converts a [GroupMembersTableData] row into a domain [GroupMember].
  static GroupMember memberToDomain(GroupMembersTableData row) {
    return GroupMember(
      id: row.id,
      groupId: row.groupId,
      userId: row.userId,
      displayName: row.displayName,
      avatarColorHex: row.avatarColorHex,
      isCurrentUser: row.isCurrentUser,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      syncStatus: SyncStatus.fromName(row.syncStatus),
    );
  }

  /// Converts a [GroupsTableData] row and its [members] into a domain [Group].
  static Group groupToDomain(
    GroupsTableData row,
    List<GroupMembersTableData> members,
  ) {
    return Group(
      id: row.id,
      name: row.name,
      currency: CurrencyCode.fromCode(row.currencyCode),
      inviteCode: row.inviteCode,
      createdByUserId: row.createdByUserId,
      members: members.map(memberToDomain).toList(growable: false),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      syncStatus: SyncStatus.fromName(row.syncStatus),
    );
  }

  /// Serializes group attributes for `sync_outbox`.
  static Map<String, Object?> groupToOutboxPayload({
    required String id,
    required String name,
    required String currencyCode,
    required String inviteCode,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? createdByUserId,
    DateTime? deletedAt,
  }) {
    return {
      'id': id,
      'name': name,
      'currency_code': currencyCode,
      'invite_code': inviteCode,
      'created_by_user_id': ?createdByUserId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
    };
  }

  /// Serializes member attributes for `sync_outbox`.
  static Map<String, Object?> memberToOutboxPayload({
    required String id,
    required String groupId,
    required String displayName,
    required String avatarColorHex,
    required bool isCurrentUser,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? userId,
    DateTime? deletedAt,
  }) {
    return {
      'id': id,
      'group_id': groupId,
      'user_id': ?userId,
      'display_name': displayName,
      'avatar_color_hex': avatarColorHex,
      'is_current_user': isCurrentUser,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      if (deletedAt != null) 'deleted_at': deletedAt.toIso8601String(),
    };
  }
}
