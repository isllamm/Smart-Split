import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';

/// Lifecycle status for `SettlementBloc`.
enum SettlementStatus {
  /// Initial uninitialized state.
  initial,

  /// Loading reactive summary stream.
  loading,

  /// Ready to display and record settlements.
  ready,

  /// Recorded a settlement successfully.
  recorded,

  /// Group missing or deleted.
  notFound,

  /// Failure occurred.
  failure,
}

/// Immutable state for `SettlementBloc`.
final class SettlementState extends Equatable {
  /// Creates a [SettlementState].
  const new({
    this.status = SettlementStatus.initial,
    this.summary,
    this.showSimplified = true,
    this.isSubmitting = false,
    this.failure,
  });

  /// Current status.
  final SettlementStatus status;

  /// Reactive group settlement summary.
  final GroupSettlementSummary? summary;

  /// Whether Simplified Minimum Cash Flow mode (`true`) or Raw mode (`false`)
  /// is active.
  final bool showSimplified;

  /// Whether a settlement write is currently in progress.
  final bool isSubmitting;

  /// Most recent failure, if any.
  final Failure? failure;

  /// Percentage reduction in transfer count when simplified vs raw.
  int get reductionPercent {
    final s = summary;
    if (s == null || s.rawTransfers.isEmpty) {
      return 0;
    }
    final rawCount = s.rawTransfers.length;
    final simplifiedCount = s.simplifiedTransfers.length;
    if (simplifiedCount >= rawCount) {
      return 0;
    }
    return (((rawCount - simplifiedCount) / rawCount) * 100).round();
  }

  /// Returns a copy with overridden fields.
  SettlementState copyWith({
    SettlementStatus? status,
    GroupSettlementSummary? summary,
    bool? showSimplified,
    bool? isSubmitting,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return SettlementState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      showSimplified: showSimplified ?? this.showSimplified,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    summary,
    showSimplified,
    isSubmitting,
    failure,
  ];
}
