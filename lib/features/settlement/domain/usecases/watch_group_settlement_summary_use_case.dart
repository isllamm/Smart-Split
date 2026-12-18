import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:smart_split/features/settlement/domain/services/balance_calculator.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';

/// Reactively combines group members, expenses, and recorded settlements to
/// compute net balances, raw pairwise debts, and Minimum Cash Flow transfers.
class WatchGroupSettlementSummaryUseCase {
  /// Creates a [WatchGroupSettlementSummaryUseCase].
  const new({
    required this._groupRepository,
    required this._expenseRepository,
    required this._settlementRepository,
    required this._balanceCalculator,
    required this._debtSimplifier,
  });

  final GroupRepository _groupRepository;
  final ExpenseRepository _expenseRepository;
  final SettlementRepository _settlementRepository;
  final BalanceCalculator _balanceCalculator;
  final DebtSimplifier _debtSimplifier;

  /// Streams a [GroupSettlementSummary] for [groupId], or `null` if the group
  /// does not exist or has been soft-deleted.
  Stream<GroupSettlementSummary?> call(String groupId) {
    return Rx.combineLatest3<
      Group?,
      List<Expense>,
      List<Settlement>,
      GroupSettlementSummary?
    >(
      _groupRepository.watchGroupById(groupId),
      _expenseRepository.watchGroupExpenses(groupId),
      _settlementRepository.watchGroupSettlements(groupId),
      (group, expenses, settlements) {
        if (group == null) {
          return null;
        }
        final memberIds = group.members.map((m) => m.id).toList();
        final balances = _balanceCalculator.computeNetBalances(
          memberIds: memberIds,
          expenses: expenses,
          settlements: settlements,
          currency: group.currency,
        );
        final rawTransfers = _balanceCalculator.computeRawPairwiseTransfers(
          expenses: expenses,
          settlements: settlements,
          currency: group.currency,
        );
        final simplified = switch (_debtSimplifier.simplify(balances)) {
          Success<List<SimplifiedTransfer>>(:final value) => value,
          Err<List<SimplifiedTransfer>>() => const <SimplifiedTransfer>[],
        };

        return GroupSettlementSummary(
          group: group,
          currency: group.currency,
          memberBalances: balances,
          rawTransfers: rawTransfers,
          simplifiedTransfers: simplified,
          recordedSettlements: settlements,
        );
      },
    );
  }
}
