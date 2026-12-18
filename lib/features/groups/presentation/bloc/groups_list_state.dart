import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/groups/domain/entities/group_summary.dart';

/// Lifecycle status for `GroupsListBloc`.
enum GroupsListStatus {
  /// Waiting for the initial Drift stream emission.
  initial,

  /// Loading or executing an action.
  loading,

  /// Reactive dashboard data loaded.
  ready,

  /// Action or stream failure (retains existing `overview` data).
  failure,
}

/// Immutable state for `GroupsListBloc`.
final class GroupsListState extends Equatable {
  /// Creates a [GroupsListState].
  const new({
    required this.overview,
    this.status = GroupsListStatus.initial,
    this.pendingSyncCount = 0,
    this.isSubmitting = false,
    this.failure,
    this.lastCreatedGroupId,
  });

  /// Initial empty dashboard state.
  factory initial() => const GroupsListState(
    overview: DashboardOverview(
      summaries: [],
      totalOwedToUser: Money.zero(CurrencyCode.egp),
      totalUserOwes: Money.zero(CurrencyCode.egp),
      netBalance: Money.zero(CurrencyCode.egp),
    ),
  );

  /// Current reactive dashboard overview.
  final DashboardOverview overview;

  /// Current bloc status.
  final GroupsListStatus status;

  /// Number of pending mutations in Drift `sync_outbox`.
  final int pendingSyncCount;

  /// Whether a write mutation is currently executing.
  final bool isSubmitting;

  /// Most recent failure, if any.
  final Failure? failure;

  /// Last created group ID for optional post-create feedback/navigation.
  final String? lastCreatedGroupId;

  /// Returns a copy with overridden fields.
  GroupsListState copyWith({
    DashboardOverview? overview,
    GroupsListStatus? status,
    int? pendingSyncCount,
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
    String? lastCreatedGroupId,
    bool clearLastCreatedGroupId = false,
  }) {
    return GroupsListState(
      overview: overview ?? this.overview,
      status: status ?? this.status,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failure: clearFailure ? null : (failure ?? this.failure),
      lastCreatedGroupId: clearLastCreatedGroupId
          ? null
          : (lastCreatedGroupId ?? this.lastCreatedGroupId),
    );
  }

  @override
  List<Object?> get props => [
    overview,
    status,
    pendingSyncCount,
    isSubmitting,
    failure,
    lastCreatedGroupId,
  ];
}
