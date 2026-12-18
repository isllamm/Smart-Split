import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/domain/repositories/sync_repository.dart';

/// Pulls remote deltas updated since the last sync cursor using LWW rules.
class PullDeltasUseCase implements UseCase<SyncReport, NoParams> {
  /// Creates a [PullDeltasUseCase].
  const new(this._repository);

  final SyncRepository _repository;

  @override
  Future<Result<SyncReport>> call(NoParams params) =>
      _repository.pullRemoteDeltas();
}
