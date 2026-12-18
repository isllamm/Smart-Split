import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/core/network/connectivity_service.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/domain/usecases/pull_deltas_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/sync_outbox_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_pending_outbox_count_use_case.dart';
import 'package:smart_split/features/sync/domain/usecases/watch_realtime_changes_use_case.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_state.dart';

class _MockSyncOutbox extends Mock implements SyncOutboxUseCase;

class _MockPullDeltas extends Mock implements PullDeltasUseCase;

class _MockWatchPendingCount extends Mock
    implements WatchPendingOutboxCountUseCase;

class _MockWatchRealtime extends Mock implements WatchRealtimeChangesUseCase;

class _MockConnectivity extends Mock implements ConnectivityService;

void main() {
  late _MockSyncOutbox syncOutbox;
  late _MockPullDeltas pullDeltas;
  late _MockWatchPendingCount watchPendingCount;
  late _MockWatchRealtime watchRealtime;
  late _MockConnectivity connectivity;
  late StreamController<bool> connectivityController;

  final t1 = DateTime.utc(2026, 12, 18, 12);
  final t2 = DateTime.utc(2026, 12, 18, 12, 5);

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    syncOutbox = _MockSyncOutbox();
    pullDeltas = _MockPullDeltas();
    watchPendingCount = _MockWatchPendingCount();
    watchRealtime = _MockWatchRealtime();
    connectivity = _MockConnectivity();
    connectivityController = StreamController<bool>.broadcast();

    when(() => syncOutbox.isCloudConfigured).thenReturn(true);
    when(() => syncOutbox.getLastSyncedAt()).thenAnswer((_) async => t1);
    when(() => syncOutbox.getActiveGroupIds()).thenAnswer((_) async => ['g1']);
    when(() => connectivity.isOnline).thenAnswer((_) async => true);
    when(() => connectivity.onConnectivityChanged)
        .thenAnswer((_) => connectivityController.stream);
    when(() => watchPendingCount()).thenAnswer((_) => Stream<int>.value(0));
    when(() => watchRealtime(any()))
        .thenAnswer((_) => const Stream<RealtimeChangeSignal>.empty());
  });

  tearDown(() async {
    await connectivityController.close();
  });

  SyncBloc buildBloc() => SyncBloc(
    syncOutbox: syncOutbox,
    pullDeltas: pullDeltas,
    watchPendingCount: watchPendingCount,
    watchRealtimeChanges: watchRealtime,
    connectivityService: connectivity,
  );

  blocTest<SyncBloc, SyncState>(
    'drains outbox then pulls deltas sequentially when SyncTriggered fires',
    build: () {
      when(() => syncOutbox(any())).thenAnswer(
        (_) async => Success(
          SyncReport(
            pushedCount: 2,
            pulledCount: 0,
            skippedPendingCount: 0,
            failedCount: 0,
            syncedAt: t1,
          ),
        ),
      );
      when(() => pullDeltas(any())).thenAnswer(
        (_) async => Success(
          SyncReport(
            pushedCount: 0,
            pulledCount: 3,
            skippedPendingCount: 0,
            failedCount: 0,
            syncedAt: t2,
          ),
        ),
      );
      return buildBloc();
    },
    act: (bloc) => bloc.add(const SyncTriggered()),
    expect: () => [
      const SyncState(status: SyncStatus.syncing, isCloudConfigured: true),
      SyncState(
        status: SyncStatus.synced,
        isCloudConfigured: true,
        lastPushedCount: 2,
        lastPulledCount: 3,
        lastSyncedAt: t2,
      ),
    ],
  );

  blocTest<SyncBloc, SyncState>(
    'suppresses Realtime echo when signal timestamp is not newer than cursor',
    seed: () => SyncState(
      status: SyncStatus.synced,
      isCloudConfigured: true,
      lastSyncedAt: t2,
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(
      SyncRealtimeEventReceived(
        RealtimeChangeSignal(table: 'expenses', groupId: 'g1', updatedAt: t1),
      ),
    ),
    expect: () => const <SyncState>[],
    verify: (_) {
      verifyNever(() => pullDeltas(any()));
    },
  );

  blocTest<SyncBloc, SyncState>(
    'runs sync automatically when connectivity transitions offline -> online',
    build: () {
      when(() => syncOutbox(any()))
          .thenAnswer((_) async => Success(SyncReport.empty(t2)));
      when(() => pullDeltas(any()))
          .thenAnswer((_) async => Success(SyncReport.empty(t2)));
      return buildBloc();
    },
    act: (bloc) {
      bloc
        ..add(const SyncConnectivityChanged(isOnline: false))
        ..add(const SyncConnectivityChanged(isOnline: true));
    },
    expect: () => [
      const SyncState(
        status: SyncStatus.offline,
        isOnline: false,
        isCloudConfigured: true,
      ),
      const SyncState(isCloudConfigured: true),
      const SyncState(status: SyncStatus.syncing, isCloudConfigured: true),
      SyncState(
        status: SyncStatus.synced,
        isCloudConfigured: true,
        lastSyncedAt: t2,
      ),
    ],
  );
}
