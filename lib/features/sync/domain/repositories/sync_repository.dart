import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';

/// Domain contract coordinating bidirectional offline-first sync between
/// Drift SQLite and the remote Supabase backend.
abstract interface class SyncRepository {
  /// Whether a live remote backend is configured.
  bool get isCloudConfigured;

  /// Drains pending `sync_outbox` entries in strict FIFO chronological order.
  Future<Result<SyncReport>> pushPendingOutbox();

  /// Pulls remote rows updated after the stored cursor using LWW while never
  /// overwriting unsent local pending outbox entries.
  Future<Result<SyncReport>> pullRemoteDeltas();

  /// Streams the live count of pending `sync_outbox` mutations.
  Stream<int> watchPendingOutboxCount();

  /// Subscribes to Realtime Postgres changes scoped to [groupIds].
  Stream<RealtimeChangeSignal> watchRealtimeChanges(List<String> groupIds);

  /// Reads the stored UTC delta cursor, or `null` if never synced.
  Future<DateTime?> getLastSyncedAt();

  /// Returns IDs of all active local groups for Realtime scoping.
  Future<List<String>> getActiveGroupIds();

  /// Joins a group by [inviteCode] via Supabase RPC + delta pull when cloud
  /// is configured, or resolves locally in offline guest mode.
  Future<Result<String>> joinGroupByInviteCode({
    required String inviteCode,
    String? displayName,
  });
}
