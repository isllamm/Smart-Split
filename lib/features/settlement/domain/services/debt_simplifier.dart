import 'dart:math' as math;

import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';

/// Minimizes the number of pairwise transfers needed to settle all group debts
/// using a deterministic Greedy Minimum Cash Flow algorithm.
///
/// Guarantees:
/// - Produces at most `M - 1` transfers for `M` non-zero members.
/// - Every member's net balance is preserved (`sum(in) - sum(out) == net`).
final class DebtSimplifier {
  /// Creates a [DebtSimplifier].
  const new();

  /// Simplifies [balances] into a minimal list of [SimplifiedTransfer]s.
  Result<List<SimplifiedTransfer>> simplify(List<MemberNetBalance> balances) {
    if (balances.isEmpty) {
      return const Success([]);
    }

    final currency = balances.first.netBalance.currency;
    final seenMembers = <String>{};
    var netSum = 0;

    final creditors = <_Node>[];
    final debtors = <_Node>[];

    for (final entry in balances) {
      if (!seenMembers.add(entry.memberId)) {
        return Err(
          ValidationFailure(
            'Duplicate member balance for ${entry.memberId}.',
            code: 'duplicate_member_balance',
          ),
        );
      }
      if (entry.netBalance.currency != currency) {
        return const Err(
          ValidationFailure(
            'All member balances must share the same currency.',
            code: 'currency_mismatch',
          ),
        );
      }

      final minor = entry.netBalance.minorUnits;
      netSum += minor;
      if (minor > 0) {
        creditors.add(_Node(entry.memberId, minor));
      } else if (minor < 0) {
        debtors.add(_Node(entry.memberId, -minor));
      }
    }

    if (netSum != 0) {
      return Err(
        ValidationFailure(
          'Sum of member net balances must equal zero, got $netSum.',
          code: 'unbalanced_ledger',
        ),
      );
    }

    final transfers = <SimplifiedTransfer>[];

    while (creditors.isNotEmpty && debtors.isNotEmpty) {
      creditors.sort(_compareNodes);
      debtors.sort(_compareNodes);

      final creditor = creditors.first;
      final debtor = debtors.first;
      final transferMinor = math.min(creditor.amount, debtor.amount);

      transfers.add(
        SimplifiedTransfer(
          fromMemberId: debtor.memberId,
          toMemberId: creditor.memberId,
          amount: Money(minorUnits: transferMinor, currency: currency),
        ),
      );

      creditor.amount -= transferMinor;
      debtor.amount -= transferMinor;

      if (creditor.amount == 0) {
        creditors.removeAt(0);
      }
      if (debtor.amount == 0) {
        debtors.removeAt(0);
      }
    }

    return Success(transfers);
  }

  static int _compareNodes(_Node a, _Node b) {
    final amountCmp = b.amount.compareTo(a.amount);
    return amountCmp != 0 ? amountCmp : a.memberId.compareTo(b.memberId);
  }
}

final class _Node {
  new(this.memberId, this.amount);

  final String memberId;
  int amount;
}
