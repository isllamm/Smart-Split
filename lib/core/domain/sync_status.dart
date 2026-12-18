/// Local-to-cloud synchronization state for offline-first entities.
enum SyncStatus {
  /// Created or modified locally and waiting in `sync_outbox`.
  pending,

  /// Confirmed synchronized with remote backend.
  synced,

  /// Exhausted retry threshold or failed validation during push.
  failed;

  /// Parses a [SyncStatus] from its stored string [name], defaulting to
  /// [SyncStatus.pending] if unrecognized.
  static SyncStatus fromName(String name) {
    for (final value in SyncStatus.values) {
      if (value.name == name) {
        return value;
      }
    }
    return SyncStatus.pending;
  }
}
