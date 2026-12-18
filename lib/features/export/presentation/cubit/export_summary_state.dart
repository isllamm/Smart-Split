import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';

/// Lifecycle status for `ExportSummaryCubit`.
enum ExportStatus {
  /// Idle and ready to generate PDF or image summary.
  initial,

  /// Building PDF bytes or capturing PNG snapshot.
  generating,

  /// File written and shared successfully.
  ready,

  /// Export failed with [ExportSummaryState.failure].
  failure,
}

/// Immutable state for `ExportSummaryCubit`.
final class ExportSummaryState extends Equatable {
  /// Creates an [ExportSummaryState].
  const new({this.status = ExportStatus.initial, this.filePath, this.failure});

  /// Current export lifecycle status.
  final ExportStatus status;

  /// Saved temporary path of the latest exported file.
  final String? filePath;

  /// Last export failure, if any.
  final Failure? failure;

  @override
  List<Object?> get props => [status, filePath, failure];
}
