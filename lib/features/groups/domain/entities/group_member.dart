import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/sync_status.dart';

/// Immutable domain entity representing a participant inside a group.
final class GroupMember extends Equatable {
  /// Creates a [GroupMember].
  const new({
    required this.id,
    required this.groupId,
    required this.displayName,
    required this.avatarColorHex,
    required this.isCurrentUser,
    required this.createdAt,
    required this.updatedAt,
    this.userId,
    this.syncStatus = SyncStatus.pending,
  });

  /// Unique member UUID v4.
  final String id;

  /// Parent group UUID.
  final String groupId;

  /// Optional linked authenticated user ID.
  final String? userId;

  /// Member display name.
  final String displayName;

  /// Hex color string for the member avatar.
  final String avatarColorHex;

  /// Whether this member represents the current local user.
  final bool isCurrentUser;

  /// UTC creation timestamp.
  final DateTime createdAt;

  /// UTC last update timestamp.
  final DateTime updatedAt;

  /// Local sync status.
  final SyncStatus syncStatus;

  /// Extracts up to two uppercase initials from [displayName].
  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      final first = parts.first;
      return first.length >= 2
          ? first.substring(0, 2).toUpperCase()
          : first.toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => [
    id,
    groupId,
    userId,
    displayName,
    avatarColorHex,
    isCurrentUser,
    createdAt,
    updatedAt,
    syncStatus,
  ];
}
