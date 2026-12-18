import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';

/// Base sealed event hierarchy for `GroupsListBloc`.
sealed class GroupsListEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Starts reactive observation of local Drift group summaries & outbox count.
final class GroupsWatchStarted extends GroupsListEvent {
  /// Creates a [GroupsWatchStarted] event.
  const new();
}

/// Requests creating a new group locally and queuing it for sync.
final class GroupCreated extends GroupsListEvent {
  /// Creates a [GroupCreated] event.
  const new({
    required this.name,
    required this.currency,
    required this.currentUserName,
    required this.otherMemberNames,
  });

  /// Group display name.
  final String name;

  /// Ledger currency.
  final CurrencyCode currency;

  /// Current local user's display name.
  final String currentUserName;

  /// Additional initial member names.
  final List<String> otherMemberNames;

  @override
  List<Object?> get props => [
    name,
    currency,
    currentUserName,
    otherMemberNames,
  ];
}

/// Requests soft-deleting an active group by [groupId].
final class GroupSoftDeleted extends GroupsListEvent {
  /// Creates a [GroupSoftDeleted] event.
  const new(this.groupId);

  /// Target group UUID.
  final String groupId;

  @override
  List<Object?> get props => [groupId];
}

/// Explicitly seeds the sample bilingual "Dahab Trip 2026" demo group.
final class DemoTripSeedRequested extends GroupsListEvent {
  /// Creates a [DemoTripSeedRequested] event.
  const new({required this.isArabic});

  /// Whether to seed Arabic or English sample labels.
  final bool isArabic;

  @override
  List<Object?> get props => [isArabic];
}
