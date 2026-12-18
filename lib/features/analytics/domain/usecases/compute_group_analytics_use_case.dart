import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/utils/largest_remainder_allocator.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';

/// Pure Dart use case computing exact integer-based spending analytics for a
/// group, guaranteeing conservation invariants on category & member totals.
class ComputeGroupAnalyticsUseCase {
  /// Creates a [ComputeGroupAnalyticsUseCase].
  const new();

  /// Computes a [GroupAnalyticsSummary] from [group] and its active [expenses].
  GroupAnalyticsSummary call({
    required Group group,
    required List<Expense> expenses,
  }) {
    final currency = group.currency;
    final categoryTotals = <ExpenseCategory, int>{};
    final categoryCounts = <ExpenseCategory, int>{};
    final paidByMember = <String, int>{
      for (final member in group.members) member.id: 0,
    };
    final owedByMember = <String, int>{
      for (final member in group.members) member.id: 0,
    };
    final dailyTotals = <DateTime, int>{};

    var totalMinor = 0;
    for (final expense in expenses) {
      final amount = expense.totalAmount.minorUnits;
      totalMinor += amount;

      categoryTotals[expense.category] =
          (categoryTotals[expense.category] ?? 0) + amount;
      categoryCounts[expense.category] =
          (categoryCounts[expense.category] ?? 0) + 1;

      paidByMember[expense.paidByMemberId] =
          (paidByMember[expense.paidByMemberId] ?? 0) + amount;

      for (final split in expense.splits) {
        owedByMember[split.memberId] =
            (owedByMember[split.memberId] ?? 0) + split.amount.minorUnits;
      }

      final utc = expense.incurredAt.toUtc();
      final day = DateTime.utc(utc.year, utc.month, utc.day);
      dailyTotals[day] = (dailyTotals[day] ?? 0) + amount;
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) {
        final diff = b.value.compareTo(a.value);
        return diff != 0 ? diff : a.key.name.compareTo(b.key.name);
      });

    final basisPoints = totalMinor > 0 && sortedCategories.isNotEmpty
        ? LargestRemainderAllocator.allocate(
            totalMinorUnits: 10000,
            weights: [for (final entry in sortedCategories) entry.value],
          )
        : List<int>.filled(sortedCategories.length, 0);

    final categoryBreakdown = [
      for (var i = 0; i < sortedCategories.length; i++)
        CategorySpendSummary(
          category: sortedCategories[i].key,
          total: Money(
            minorUnits: sortedCategories[i].value,
            currency: currency,
          ),
          expenseCount: categoryCounts[sortedCategories[i].key] ?? 0,
          shareBasisPoints: basisPoints[i],
        ),
    ];

    final memberContributions =
        [
          for (final member in group.members)
            MemberContributionSummary(
              memberId: member.id,
              displayName: member.displayName,
              avatarColorHex: member.avatarColorHex,
              totalPaid: Money(
                minorUnits: paidByMember[member.id] ?? 0,
                currency: currency,
              ),
              totalFairShare: Money(
                minorUnits: owedByMember[member.id] ?? 0,
                currency: currency,
              ),
              netBalance: Money(
                minorUnits:
                    (paidByMember[member.id] ?? 0) -
                    (owedByMember[member.id] ?? 0),
                currency: currency,
              ),
            ),
        ]..sort((a, b) {
          final diff = b.totalPaid.minorUnits.compareTo(a.totalPaid.minorUnits);
          return diff != 0 ? diff : a.displayName.compareTo(b.displayName);
        });

    final topContributor = totalMinor > 0 && memberContributions.isNotEmpty
        ? memberContributions.first
        : null;

    final sortedDays = dailyTotals.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final dailySpend = [
      for (final entry in sortedDays)
        DailySpendPoint(
          dayUtc: entry.key,
          total: Money(minorUnits: entry.value, currency: currency),
        ),
    ];

    return GroupAnalyticsSummary(
      groupId: group.id,
      groupName: group.name,
      currency: currency,
      totalSpent: Money(minorUnits: totalMinor, currency: currency),
      expenseCount: expenses.length,
      topContributor: topContributor,
      categoryBreakdown: categoryBreakdown,
      memberContributions: memberContributions,
      dailySpend: dailySpend,
    );
  }
}
