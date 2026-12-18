import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Watches Supabase Realtime change events for the caller's active groups.
class WatchRealtimeChangesUseCase {
  /// Creates a [WatchRealtimeChangesUseCase].
  const new(this._repository);

  final SyncRepository _repository;

  /// Streams [RealtimeChangeSignal] events for [groupIds].
  Stream<RealtimeChangeSignal> call(List<String> groupIds) =>
      _repository.watchRealtimeChanges(groupIds);
}
