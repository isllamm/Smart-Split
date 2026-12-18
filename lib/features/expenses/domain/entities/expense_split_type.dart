/// Supported expense split calculation modes.
enum ExpenseSplitType {
  /// Divided equally across participants.
  equal,

  /// Explicit exact minor-unit amounts per participant.
  exact,

  /// Percentage shares expressed in basis points.
  percentage,

  /// Line-item receipt assignment with proportional tax/service/discount.
  itemized;

  /// Parses an [ExpenseSplitType] from its stored [name], defaulting to
  /// [ExpenseSplitType.equal].
  static ExpenseSplitType fromName(String name) {
    for (final value in ExpenseSplitType.values) {
      if (value.name == name) {
        return value;
      }
    }
    return ExpenseSplitType.equal;
  }
}
