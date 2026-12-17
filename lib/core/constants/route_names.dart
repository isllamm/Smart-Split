/// Typed route paths and names for Smart Split navigation and deep links.
abstract final class RouteNames {
  /// Root groups dashboard path.
  static const String groups = '/groups';

  /// Group detail path template.
  static const String groupDetail = '/groups/:groupId';

  /// AI receipt scanner path template.
  static const String receiptScan = '/groups/:groupId/scan';

  /// Interactive split canvas path template.
  static const String splitCanvas = '/groups/:groupId/split';

  /// Group debt settlement path template.
  static const String settlement = '/groups/:groupId/settle';

  /// Group spending analytics path template.
  static const String analytics = '/groups/:groupId/analytics';

  /// Authentication screen path.
  static const String auth = '/auth';

  /// Deep link invite join path template.
  static const String joinGroup = '/join/:inviteCode';
}
