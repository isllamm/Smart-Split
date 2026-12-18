import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_summary.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:smart_split/features/settlement/domain/services/balance_calculator.dart';

/// Reactively computes per-group summaries and cross-group net balance totals
/// for the dashboard.
class WatchDashboardSummariesUseCase {
  /// Creates a [WatchDashboardSummariesUseCase].
  const new({
    required this._groupRepository,
    required this._expenseRepository,
    required this._settlementRepository,
    required this._balanceCalculator,
  });

  final GroupRepository _groupRepository;
  final ExpenseRepository _expenseRepository;
  final SettlementRepository _settlementRepository;
  final BalanceCalculator _balanceCalculator;

  /// Streams the live [DashboardOverview].
  Stream<DashboardOverview> call() {
    return Rx.combineLatest3<
      List<Group>,
      List<Expense>,
      List<Settlement>,
      DashboardOverview
    >(
      _groupRepository.watchGroups(),
      _expenseRepository.watchAllActiveExpenses(),
      _settlementRepository.watchAllActiveSettlements(),
      (groups, expenses, settlements) {
        final primaryCurrency = groups.isNotEmpty
            ? groups.first.currency
            : CurrencyCode.egp;
        var owedToUserMinor = 0;
        var userOwesMinor = 0;
        final summaries = <GroupSummary>[];

        for (final group in groups) {
          final groupExpenses = expenses
              .where((e) => e.groupId == group.id)
              .toList();
          final groupSettlements = settlements
              .where((s) => s.groupId == group.id)
              .toList();

          final totalSpentMinor = groupExpenses.fold<int>(
            0,
            (sum, e) => sum + e.totalAmount.minorUnits,
          );

          final balances = _balanceCalculator.computeNetBalances(
            memberIds: group.members.map((m) => m.id).toList(),
            expenses: groupExpenses,
            settlements: groupSettlements,
            currency: group.currency,
          );

          final currentMemberId = group.currentUserMember?.id;
          var currentNetMinor = 0;
          if (currentMemberId != null) {
            for (final balance in balances) {
              if (balance.memberId == currentMemberId) {
                currentNetMinor = balance.netBalance.minorUnits;
                break;
              }
            }
          }

          if (group.currency == primaryCurrency) {
            if (currentNetMinor > 0) {
              owedToUserMinor += currentNetMinor;
            } else if (currentNetMinor < 0) {
              userOwesMinor += -currentNetMinor;
            }
          }

          summaries.add(
            GroupSummary(
              group: group,
              expenseCount: groupExpenses.length,
              currentUserNetBalance: Money(
                minorUnits: currentNetMinor,
                currency: group.currency,
              ),
              totalSpent: Money(
                minorUnits: totalSpentMinor,
                currency: group.currency,
              ),
            ),
          );
        }

        return DashboardOverview(
          summaries: summaries,
          totalOwedToUser: Money(
            minorUnits: owedToUserMinor,
            currency: primaryCurrency,
          ),
          totalUserOwes: Money(
            minorUnits: userOwesMinor,
            currency: primaryCurrency,
          ),
          netBalance: Money(
            minorUnits: owedToUserMinor - userOwesMinor,
            currency: primaryCurrency,
          ),
        );
      },
    );
  }
}
