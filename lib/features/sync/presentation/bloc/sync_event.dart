import 'package:equatable/equatable.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';

/// Base sealed event class for `SyncBloc`.
sealed class SyncEvent extends Equatable {
  /// Creates a [SyncEvent].
  const new();

  @override
  List<Object?> get props => const [];
}

/// Starts watching pending outbox count and network connectivity changes.
final class SyncStarted extends SyncEvent {
  /// Creates a [SyncStarted] event.
  const new();
}

/// Manually or automatically triggers a full push-then-pull sync cycle.
final class SyncTriggered extends SyncEvent {
  /// Creates a [SyncTriggered] event.
  const new();
}

/// Signals a connectivity transition from `ConnectivityService`.
final class SyncConnectivityChanged extends SyncEvent {
  /// Creates a [SyncConnectivityChanged] event.
  const new({required this.isOnline});

  /// Whether a network interface is currently connected.
  final bool isOnline;

  @override
  List<Object?> get props => [isOnline];
}

/// Signals a Realtime Postgres change event for an active group.
final class SyncRealtimeEventReceived extends SyncEvent {
  /// Creates a [SyncRealtimeEventReceived] event.
  const new(this.signal);

  /// Incoming Realtime change payload metadata.
  final RealtimeChangeSignal signal;

  @override
  List<Object?> get props => [signal];
}
