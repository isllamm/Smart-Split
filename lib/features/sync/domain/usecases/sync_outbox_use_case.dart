import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Pushes pending local outbox mutations to Supabase in FIFO order.
class SyncOutboxUseCase implements UseCase<SyncReport, NoParams> {
  /// Creates a [SyncOutboxUseCase].
  const new(this._repository);

  final SyncRepository _repository;

  /// Whether a remote cloud backend is configured.
  bool get isCloudConfigured => _repository.isCloudConfigured;

  /// Reads the latest stored UTC sync cursor.
  Future<DateTime?> getLastSyncedAt() => _repository.getLastSyncedAt();

  /// Returns IDs of active local groups for Realtime channel scoping.
  Future<List<String>> getActiveGroupIds() => _repository.getActiveGroupIds();

  @override
  Future<Result<SyncReport>> call(NoParams params) =>
      _repository.pushPendingOutbox();
}
