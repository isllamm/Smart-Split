import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';

/// Lifecycle status for `SyncBloc`.
enum SyncStatus {
  /// Idle and waiting for local edits or remote signals.
  idle,

  /// Actively draining outbox and pulling remote deltas.
  syncing,

  /// Last sync cycle succeeded cleanly.
  synced,

  /// Device has no network connectivity.
  offline,

  /// Last sync cycle encountered an error.
  error,
}

/// Immutable state for `SyncBloc`.
final class SyncState extends Equatable {
  /// Creates a [SyncState].
  const new({
    this.status = SyncStatus.idle,
    this.isOnline = true,
    this.pendingCount = 0,
    this.isCloudConfigured = false,
    this.lastSyncedAt,
    this.lastPushedCount = 0,
    this.lastPulledCount = 0,
    this.failure,
  });

  /// Current synchronization lifecycle status.
  final SyncStatus status;

  /// Whether the device currently reports network connectivity.
  final bool isOnline;

  /// Live number of pending `sync_outbox` entries.
  final int pendingCount;

  /// Whether a Supabase cloud backend is configured.
  final bool isCloudConfigured;

  /// Latest successful UTC delta cursor.
  final DateTime? lastSyncedAt;

  /// Pushed row count from the most recent sync cycle.
  final int lastPushedCount;

  /// Pulled row count from the most recent sync cycle.
  final int lastPulledCount;

  /// Latest failure, if any.
  final Failure? failure;

  /// Returns a copy with overridden properties.
  SyncState copyWith({
    SyncStatus? status,
    bool? isOnline,
    int? pendingCount,
    bool? isCloudConfigured,
    DateTime? lastSyncedAt,
    int? lastPushedCount,
    int? lastPulledCount,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return SyncState(
      status: status ?? this.status,
      isOnline: isOnline ?? this.isOnline,
      pendingCount: pendingCount ?? this.pendingCount,
      isCloudConfigured: isCloudConfigured ?? this.isCloudConfigured,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastPushedCount: lastPushedCount ?? this.lastPushedCount,
      lastPulledCount: lastPulledCount ?? this.lastPulledCount,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    isOnline,
    pendingCount,
    isCloudConfigured,
    lastSyncedAt,
    lastPushedCount,
    lastPulledCount,
    failure,
  ];
}
