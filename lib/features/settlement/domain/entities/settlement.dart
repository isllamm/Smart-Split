import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/sync_status.dart';

/// Immutable domain entity representing a recorded debt settlement transfer
/// between two group members.
final class Settlement extends Equatable {
  /// Creates a [Settlement].
  const new({
    required this.id,
    required this.groupId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.settledAt,
    required this.updatedAt,
    this.syncStatus = SyncStatus.pending,
  });

  /// Unique settlement UUID v4.
  final String id;

  /// Parent group UUID.
  final String groupId;

  /// Debtor member ID who paid the settlement.
  final String fromMemberId;

  /// Creditor member ID who received the settlement.
  final String toMemberId;

  /// Strictly positive settled amount.
  final Money amount;

  /// UTC timestamp when settled.
  final DateTime settledAt;

  /// UTC last update timestamp.
  final DateTime updatedAt;

  /// Local sync status.
  final SyncStatus syncStatus;

  @override
  List<Object?> get props => [
    id,
    groupId,
    fromMemberId,
    toMemberId,
    amount,
    settledAt,
    updatedAt,
    syncStatus,
  ];
}
