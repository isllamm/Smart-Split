import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/core/network/connectivity_service.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/domain/usecases/pull_deltas_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/sync_outbox_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_pending_outbox_count_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_realtime_changes_use_case.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_state.dart';

/// App-wide synchronization BLoC using `sequential()` event processing so
/// outbox pushes and delta pulls never race out of chronological order.
final class SyncBloc extends Bloc<SyncEvent, SyncState> {
  /// Creates a [SyncBloc].
  new({
    required this._syncOutbox,
    required this._pullDeltas,
    required this._watchPendingCount,
    required this._watchRealtimeChanges,
    required this._connectivityService,
  }) : super(SyncState(isCloudConfigured: _syncOutbox.isCloudConfigured)) {
    on<SyncStarted>(_onStarted, transformer: restartable());
    on<SyncTriggered>(_onSyncTriggered, transformer: sequential());
    on<SyncConnectivityChanged>(
      _onConnectivityChanged,
      transformer: sequential(),
    );
    on<SyncRealtimeEventReceived>(
      _onRealtimeEventReceived,
      transformer: sequential(),
    );
  }

  final SyncOutboxUseCase _syncOutbox;
  final PullDeltasUseCase _pullDeltas;
  final WatchPendingOutboxCountUseCase _watchPendingCount;
  final WatchRealtimeChangesUseCase _watchRealtimeChanges;
  final ConnectivityService _connectivityService;

  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<RealtimeChangeSignal>? _realtimeSub;

  Future<void> _onStarted(SyncStarted event, Emitter<SyncState> emit) async {
    final online = await _connectivityService.isOnline;
    final lastCursor = await _syncOutbox.getLastSyncedAt();

    emit(
      state.copyWith(
        isOnline: online,
        isCloudConfigured: _syncOutbox.isCloudConfigured,
        lastSyncedAt: lastCursor,
        status: online ? SyncStatus.idle : SyncStatus.offline,
      ),
    );

    await _connectivitySub?.cancel();
    _connectivitySub = _connectivityService.onConnectivityChanged.listen(
      (isOnline) => add(SyncConnectivityChanged(isOnline: isOnline)),
    );

    await _attachRealtimeSubscription();

    await emit.forEach<int>(
      _watchPendingCount(),
      onData: (count) => state.copyWith(pendingCount: count),
    );
  }

  Future<void> _onConnectivityChanged(
    SyncConnectivityChanged event,
    Emitter<SyncState> emit,
  ) async {
    final wasOffline = !state.isOnline;
    emit(
      state.copyWith(
        isOnline: event.isOnline,
        status: event.isOnline ? SyncStatus.idle : SyncStatus.offline,
        clearFailure: event.isOnline,
      ),
    );

    if (event.isOnline && wasOffline) {
      await _runFullSync(emit);
    }
  }

  Future<void> _onSyncTriggered(
    SyncTriggered event,
    Emitter<SyncState> emit,
  ) async {
    if (!state.isOnline) {
      emit(state.copyWith(status: SyncStatus.offline));
      return;
    }
    await _runFullSync(emit);
  }

  Future<void> _onRealtimeEventReceived(
    SyncRealtimeEventReceived event,
    Emitter<SyncState> emit,
  ) async {
    // Echo suppression: ignore changes not newer than our persisted cursor.
    final signalUpdated = event.signal.updatedAt;
    final cursor = state.lastSyncedAt;
    if (signalUpdated != null &&
        cursor != null &&
        !signalUpdated.isAfter(cursor)) {
      return;
    }
    if (!state.isOnline) {
      return;
    }
    emit(state.copyWith(status: SyncStatus.syncing, clearFailure: true));
    final pullResult = await _pullDeltas(const NoParams());
    switch (pullResult) {
      case Success<SyncReport>(:final value):
        emit(
          state.copyWith(
            status: SyncStatus.synced,
            lastPulledCount: value.pulledCount,
            lastSyncedAt: value.syncedAt,
            clearFailure: true,
          ),
        );
      case Err<SyncReport>(:final failure):
        emit(state.copyWith(status: SyncStatus.error, failure: failure));
    }
  }

  Future<void> _runFullSync(Emitter<SyncState> emit) async {
    if (!_syncOutbox.isCloudConfigured) {
      emit(state.copyWith(status: SyncStatus.idle, clearFailure: true));
      return;
    }

    emit(state.copyWith(status: SyncStatus.syncing, clearFailure: true));

    final pushResult = await _syncOutbox(const NoParams());
    if (pushResult is Err<SyncReport>) {
      emit(
        state.copyWith(status: SyncStatus.error, failure: pushResult.failure),
      );
      return;
    }
    final pushed = (pushResult as Success<SyncReport>).value.pushedCount;

    final pullResult = await _pullDeltas(const NoParams());
    switch (pullResult) {
      case Success<SyncReport>(:final value):
        await _attachRealtimeSubscription();
        emit(
          state.copyWith(
            status: SyncStatus.synced,
            lastPushedCount: pushed,
            lastPulledCount: value.pulledCount,
            lastSyncedAt: value.syncedAt,
            clearFailure: true,
          ),
        );
      case Err<SyncReport>(:final failure):
        emit(
          state.copyWith(
            status: SyncStatus.error,
            lastPushedCount: pushed,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _attachRealtimeSubscription() async {
    if (!_syncOutbox.isCloudConfigured) {
      return;
    }
    final groupIds = await _syncOutbox.getActiveGroupIds();
    await _realtimeSub?.cancel();
    if (groupIds.isEmpty) {
      return;
    }
    _realtimeSub = _watchRealtimeChanges(groupIds)
        .listen((signal) => add(SyncRealtimeEventReceived(signal)));
  }

  @override
  Future<void> close() async {
    await _connectivitySub?.cancel();
    await _realtimeSub?.cancel();
    await super.close();
  }
}
