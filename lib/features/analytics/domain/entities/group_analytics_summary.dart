import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';

/// Aggregated spending total and exact share percentage for one category.
final class CategorySpendSummary extends Equatable {
  /// Creates a [CategorySpendSummary].
  const new({
    required this.category,
    required this.total,
    required this.expenseCount,
    required this.shareBasisPoints,
  });

  /// Expense category bucket.
  final ExpenseCategory category;

  /// Sum of expenses in this category in integer minor units.
  final Money total;

  /// Number of expenses belonging to [category].
  final int expenseCount;

  /// Share of total group spend in basis points (`0..10000`, e.g. `4250` =
  /// `42.50%`), allocated with Hamilton's Largest Remainder Method so all
  /// categories sum to exactly `10000`.
  final int shareBasisPoints;

  /// Display percentage (`0..100`).
  double get sharePercent => shareBasisPoints / 100.0;

  @override
  List<Object?> get props => [category, total, expenseCount, shareBasisPoints];
}

/// Per-member contribution summary comparing amount paid vs fair share owed.
final class MemberContributionSummary extends Equatable {
  /// Creates a [MemberContributionSummary].
  const new({
    required this.memberId,
    required this.displayName,
    required this.avatarColorHex,
    required this.totalPaid,
    required this.totalFairShare,
    required this.netBalance,
  });

  /// Group member UUID.
  final String memberId;

  /// Member display name.
  final String displayName;

  /// Avatar hex badge color.
  final String avatarColorHex;

  /// Total paid by this member in integer minor units.
  final Money totalPaid;

  /// Total fair share owed by this member across splits.
  final Money totalFairShare;

  /// `totalPaid - totalFairShare`.
  final Money netBalance;

  @override
  List<Object?> get props => [
    memberId,
    displayName,
    avatarColorHex,
    totalPaid,
    totalFairShare,
    netBalance,
  ];
}

/// Total group spending aggregated on a single UTC calendar day.
final class DailySpendPoint extends Equatable {
  /// Creates a [DailySpendPoint].
  const new({required this.dayUtc, required this.total});

  /// Midnight UTC date bucket.
  final DateTime dayUtc;

  /// Sum of expenses incurred on [dayUtc].
  final Money total;

  @override
  List<Object?> get props => [dayUtc, total];
}

/// Complete analytics snapshot for one group computed purely from integer
/// [Money] minor units.
final class GroupAnalyticsSummary extends Equatable {
  /// Creates a [GroupAnalyticsSummary].
  const new({
    required this.groupId,
    required this.groupName,
    required this.currency,
    required this.totalSpent,
    required this.expenseCount,
    required this.categoryBreakdown,
    required this.memberContributions,
    required this.dailySpend,
    this.topContributor,
  });

  /// Target group UUID.
  final String groupId;

  /// Group name.
  final String groupName;

  /// Group ledger currency.
  final CurrencyCode currency;

  /// Total spend across all active expenses.
  final Money totalSpent;

  /// Active expense count.
  final int expenseCount;

  /// Highest-contributing member, or `null` when total spend is zero.
  final MemberContributionSummary? topContributor;

  /// Categories sorted descending by total spend.
  final List<CategorySpendSummary> categoryBreakdown;

  /// Members sorted descending by total paid.
  final List<MemberContributionSummary> memberContributions;

  /// Daily spending points sorted chronologically ascending.
  final List<DailySpendPoint> dailySpend;

  @override
  List<Object?> get props => [
    groupId,
    groupName,
    currency,
    totalSpent,
    expenseCount,
    topContributor,
    categoryBreakdown,
    memberContributions,
    dailySpend,
  ];
}
