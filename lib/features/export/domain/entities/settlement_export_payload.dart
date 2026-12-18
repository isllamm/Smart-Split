import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';

/// Pure Dart payload passed to bilingual PDF and share-card generators.
final class SettlementExportPayload extends Equatable {
  /// Creates a [SettlementExportPayload].
  const new({
    required this.groupName,
    required this.inviteCode,
    required this.currency,
    required this.totalSpent,
    required this.memberBalances,
    required this.simplifiedTransfers,
    required this.recordedSettlements,
    required this.memberNames,
    required this.isArabic,
    required this.generatedAt,
  });

  /// Group display name.
  final String groupName;

  /// Shareable invite code.
  final String inviteCode;

  /// Ledger currency.
  final CurrencyCode currency;

  /// Total group spending represented in integer minor units.
  final Money totalSpent;

  /// Net balances across members (`sum == 0`).
  final List<MemberNetBalance> memberBalances;

  /// Minimum Cash Flow transfers.
  final List<SimplifiedTransfer> simplifiedTransfers;

  /// Already recorded settlement payments.
  final List<Settlement> recordedSettlements;

  /// Lookup map of member UUID -> display name.
  final Map<String, String> memberNames;

  /// Renders Arabic RTL layout when `true`, English LTR when `false`.
  final bool isArabic;

  /// UTC timestamp when the report was generated.
  final DateTime generatedAt;

  @override
  List<Object?> get props => [
    groupName,
    inviteCode,
    currency,
    totalSpent,
    memberBalances,
    simplifiedTransfers,
    recordedSettlements,
    memberNames,
    isArabic,
    generatedAt,
  ];
}
