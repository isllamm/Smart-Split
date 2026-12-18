import 'package:equatable/equatable.dart';

/// Immutable summary produced by a single push or delta-pull sync cycle.
final class SyncReport extends Equatable {
  /// Creates a [SyncReport].
  const new({
    required this.pushedCount,
    required this.pulledCount,
    required this.skippedPendingCount,
    required this.failedCount,
    required this.syncedAt,
  });

  /// Empty report used when no remote work occurred.
  const new empty(this.syncedAt)
    : pushedCount = 0,
      pulledCount = 0,
      skippedPendingCount = 0,
      failedCount = 0;

  /// Number of outbox mutations pushed and acknowledged by the server.
  final int pushedCount;

  /// Number of remote rows applied into Drift via LWW.
  final int pulledCount;

  /// Number of remote rows skipped to protect unsent local pending edits.
  final int skippedPendingCount;

  /// Number of outbox mutations that failed and had their retry incremented.
  final int failedCount;

  /// UTC timestamp recorded when this cycle finished.
  final DateTime syncedAt;

  @override
  List<Object?> get props => [
    pushedCount,
    pulledCount,
    skippedPendingCount,
    failedCount,
    syncedAt,
  ];
}
