import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Observes the number of local mutations queued in `sync_outbox`.
class WatchPendingOutboxCountUseCase {
  /// Creates a [WatchPendingOutboxCountUseCase].
  const new(this._repository);

  final SyncRepository _repository;

  /// Streams the live pending outbox row count.
  Stream<int> call() => _repository.watchPendingOutboxCount();
}
