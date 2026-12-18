/// Spending categories supported by Smart Split expenses and analytics.
enum ExpenseCategory {
  /// Food, restaurants, cafes, and groceries.
  food,

  /// Hotels, camps, rentals, and lodging.
  accommodation,

  /// Flights, buses, rideshares, and fuel.
  transport,

  /// Tours, tickets, and group activities.
  activities,

  /// Electricity, water, internet, and shared bills.
  utilities,

  /// Miscellaneous shared expenses.
  other;

  /// Parses an [ExpenseCategory] from its stored [name], defaulting to
  /// [ExpenseCategory.other].
  static ExpenseCategory fromName(String name) {
    for (final value in ExpenseCategory.values) {
      if (value.name == name) {
        return value;
      }
    }
    return ExpenseCategory.other;
  }
}
