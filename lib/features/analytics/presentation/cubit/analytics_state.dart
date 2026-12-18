import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';

/// Lifecycle status for `AnalyticsCubit`.
enum AnalyticsStatus {
  /// Subscribing to group and expense streams.
  loading,

  /// Analytics snapshot computed and ready to render.
  ready,

  /// Target group does not exist or has been soft-deleted.
  notFound,

  /// Stream or computation error occurred.
  failure,
}

/// Immutable state for `AnalyticsCubit`.
final class AnalyticsState extends Equatable {
  /// Creates an [AnalyticsState].
  const new({
    this.status = AnalyticsStatus.loading,
    this.summary,
    this.selectedCategoryIndex,
    this.failure,
  });

  /// Current view status.
  final AnalyticsStatus status;

  /// Latest computed spending analytics summary.
  final GroupAnalyticsSummary? summary;

  /// Currently tapped donut slice index, if any.
  final int? selectedCategoryIndex;

  /// Latest error, if any.
  final Failure? failure;

  /// Returns a copy with overridden properties.
  AnalyticsState copyWith({
    AnalyticsStatus? status,
    GroupAnalyticsSummary? summary,
    int? selectedCategoryIndex,
    bool clearSelectedCategory = false,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AnalyticsState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      selectedCategoryIndex: clearSelectedCategory
          ? null
          : (selectedCategoryIndex ?? this.selectedCategoryIndex),
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, summary, selectedCategoryIndex, failure];
}
