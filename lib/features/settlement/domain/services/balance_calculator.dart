import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/raw_debt_transfer.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';

/// Pure integer-minor-unit ledger calculator computing per-member net balances
/// and unsimplified pairwise transfers from active expenses and settlements.
final class BalanceCalculator {
  /// Creates a [BalanceCalculator].
  const new();

  /// Computes net balances for all [memberIds] in [currency].
  ///
  /// Positive net means owed to the member; negative means the member owes.
  /// Guaranteed invariant: `sum(netBalances) == 0` when all expenses have
  /// valid splits summing to their total.
  List<MemberNetBalance> computeNetBalances({
    required List<String> memberIds,
    required List<Expense> expenses,
    required List<Settlement> settlements,
    required CurrencyCode currency,
  }) {
    final nets = <String, int>{for (final id in memberIds) id: 0};

    for (final expense in expenses) {
      nets[expense.paidByMemberId] =
          (nets[expense.paidByMemberId] ?? 0) + expense.totalAmount.minorUnits;
      for (final split in expense.splits) {
        nets[split.memberId] =
            (nets[split.memberId] ?? 0) - split.amount.minorUnits;
      }
    }

    for (final settlement in settlements) {
      nets[settlement.fromMemberId] =
          (nets[settlement.fromMemberId] ?? 0) + settlement.amount.minorUnits;
      nets[settlement.toMemberId] =
          (nets[settlement.toMemberId] ?? 0) - settlement.amount.minorUnits;
    }

    return [
      for (final id in memberIds)
        MemberNetBalance(
          memberId: id,
          netBalance: Money(minorUnits: nets[id] ?? 0, currency: currency),
        ),
    ];
  }

  /// Computes bilateral pairwise debts netted only between each direct pair
  /// (before global Minimum Cash Flow graph simplification).
  List<RawDebtTransfer> computeRawPairwiseTransfers({
    required List<Expense> expenses,
    required List<Settlement> settlements,
    required CurrencyCode currency,
  }) {
    final directed = <String, Map<String, int>>{};

    void addFlow(String fromId, String toId, int minorUnits) {
      if (fromId == toId || minorUnits == 0) {
        return;
      }
      if (fromId.compareTo(toId) < 0) {
        final inner = directed.putIfAbsent(fromId, () => <String, int>{});
        inner[toId] = (inner[toId] ?? 0) + minorUnits;
      } else {
        final inner = directed.putIfAbsent(toId, () => <String, int>{});
        inner[fromId] = (inner[fromId] ?? 0) - minorUnits;
      }
    }

    for (final expense in expenses) {
      for (final split in expense.splits) {
        addFlow(
          split.memberId,
          expense.paidByMemberId,
          split.amount.minorUnits,
        );
      }
    }

    for (final settlement in settlements) {
      // Settling from A -> B reduces A's bilateral debt toward B.
      addFlow(
        settlement.toMemberId,
        settlement.fromMemberId,
        settlement.amount.minorUnits,
      );
    }

    final result = <RawDebtTransfer>[];
    final firstKeys = directed.keys.toList()..sort();
    for (final a in firstKeys) {
      final secondMap = directed[a]!;
      final secondKeys = secondMap.keys.toList()..sort();
      for (final b in secondKeys) {
        final net = secondMap[b] ?? 0;
        if (net > 0) {
          result.add(
            RawDebtTransfer(
              fromMemberId: a,
              toMemberId: b,
              amount: Money(minorUnits: net, currency: currency),
            ),
          );
        } else if (net < 0) {
          result.add(
            RawDebtTransfer(
              fromMemberId: b,
              toMemberId: a,
              amount: Money(minorUnits: -net, currency: currency),
            ),
          );
        }
      }
    }

    return result;
  }
}
