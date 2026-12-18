/// Constants governing offline outbox synchronization and deep linking.
abstract final class SyncConstants {
  /// Maximum push retry attempts before an outbox entry is parked as failed.
  static const int maxRetryCount = 5;

  /// Base exponential backoff delay in seconds between retry attempts.
  static const int baseBackoffSeconds = 2;

  /// Key used in `sync_metadata` to store the latest UTC delta sync cursor.
  static const String lastSyncedAtKey = 'last_synced_at';

  /// Custom URI scheme registered on iOS and Android for invite deep links.
  static const String deepLinkScheme = 'smartsplit';

  /// Host segment for invite links (`smartsplit://join/:inviteCode`).
  static const String deepLinkJoinHost = 'join';
}
