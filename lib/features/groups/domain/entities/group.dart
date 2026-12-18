import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/sync_status.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

/// Immutable domain entity representing an expense-sharing group.
final class Group extends Equatable {
  /// Creates a [Group].
  const new({
    required this.id,
    required this.name,
    required this.currency,
    required this.inviteCode,
    required this.members,
    required this.createdAt,
    required this.updatedAt,
    this.createdByUserId,
    this.syncStatus = SyncStatus.pending,
  });

  /// Unique group UUID v4.
  final String id;

  /// Human-readable group name.
  final String name;

  /// Group ledger currency.
  final CurrencyCode currency;

  /// Shareable invite code (e.g. `SPLIT-A9K2`).
  final String inviteCode;

  /// Optional creator user ID.
  final String? createdByUserId;

  /// Active members belonging to this group.
  final List<GroupMember> members;

  /// UTC creation timestamp.
  final DateTime createdAt;

  /// UTC last update timestamp.
  final DateTime updatedAt;

  /// Local sync status.
  final SyncStatus syncStatus;

  /// Returns the member marked as [GroupMember.isCurrentUser], or the first
  /// member if none is flagged.
  GroupMember? get currentUserMember {
    for (final member in members) {
      if (member.isCurrentUser) {
        return member;
      }
    }
    return members.isEmpty ? null : members.first;
  }

  @override
  List<Object?> get props => [
    id,
    name,
    currency,
    inviteCode,
    createdByUserId,
    members,
    createdAt,
    updatedAt,
    syncStatus,
  ];
}
