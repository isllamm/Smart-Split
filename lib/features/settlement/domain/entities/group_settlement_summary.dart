import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/raw_debt_transfer.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';

/// Complete reactive settlement view model for a single group.
final class GroupSettlementSummary extends Equatable {
  /// Creates a [GroupSettlementSummary].
  const new({
    required this.group,
    required this.currency,
    required this.memberBalances,
    required this.rawTransfers,
    required this.simplifiedTransfers,
    required this.recordedSettlements,
  });

  /// Parent group entity with active members.
  final Group group;

  /// Group ledger currency.
  final CurrencyCode currency;

  /// Net balance per member (`sum == 0`).
  final List<MemberNetBalance> memberBalances;

  /// Unsimplified pairwise bilateral debts ("Before" view).
  final List<RawDebtTransfer> rawTransfers;

  /// Minimum Cash Flow transfers ("After" view).
  final List<SimplifiedTransfer> simplifiedTransfers;

  /// Previously recorded settlements in chronological descending order.
  final List<Settlement> recordedSettlements;

  @override
  List<Object?> get props => [
    group,
    currency,
    memberBalances,
    rawTransfers,
    simplifiedTransfers,
    recordedSettlements,
  ];
}
