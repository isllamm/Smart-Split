/// Typed bundle of remote delta rows pulled from Supabase PostgREST.
final class RemoteDeltaBundle {
  /// Creates a [RemoteDeltaBundle].
  const new({
    this.groups = const [],
    this.groupMembers = const [],
    this.expenses = const [],
    this.expenseSplits = const [],
    this.expenseItems = const [],
    this.settlements = const [],
  });

  /// Remote `groups` rows updated after the sync cursor.
  final List<Map<String, Object?>> groups;

  /// Remote `group_members` rows updated after the sync cursor.
  final List<Map<String, Object?>> groupMembers;

  /// Remote `expenses` rows updated after the sync cursor.
  final List<Map<String, Object?>> expenses;

  /// Remote `expense_splits` rows attached to [expenses].
  final List<Map<String, Object?>> expenseSplits;

  /// Remote `expense_items` rows attached to [expenses].
  final List<Map<String, Object?>> expenseItems;

  /// Remote `settlements` rows updated after the sync cursor.
  final List<Map<String, Object?>> settlements;

  /// Whether no remote changes were returned.
  bool get isEmpty =>
      groups.isEmpty &&
      groupMembers.isEmpty &&
      expenses.isEmpty &&
      settlements.isEmpty;
}
