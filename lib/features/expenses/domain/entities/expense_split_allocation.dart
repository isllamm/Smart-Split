import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';

/// Resulting monetary share owed by a single group member for an expense.
final class ExpenseSplitAllocation extends Equatable {
  /// Creates an [ExpenseSplitAllocation].
  const new({required this.memberId, required this.amount});

  /// Target group member identifier.
  final String memberId;

  /// Exact allocated monetary share.
  final Money amount;

  @override
  List<Object?> get props => [memberId, amount];
}

/// Participant input passed into a `SplitStrategy`.
final class SplitParticipantInput extends Equatable {
  /// Creates a [SplitParticipantInput].
  const new({
    required this.memberId,
    this.exactMinorUnits,
    this.percentageBasisPoints,
  });

  /// Participant member identifier.
  final String memberId;

  /// Explicit exact minor-unit share used by exact split strategies.
  final int? exactMinorUnits;

  /// Share percentage in basis points (`10000` = `100.00%`).
  final int? percentageBasisPoints;

  @override
  List<Object?> get props => [memberId, exactMinorUnits, percentageBasisPoints];
}

/// Line item input for itemized receipt splitting.
final class ReceiptLineItemInput extends Equatable {
  /// Creates a [ReceiptLineItemInput].
  const new({
    required this.itemId,
    required this.name,
    required this.totalMinorUnits,
    required this.assignedMemberIds,
  });

  /// Unique line item identifier.
  final String itemId;

  /// Display name of the line item.
  final String name;

  /// Total line price in integer minor units.
  final int totalMinorUnits;

  /// Member IDs sharing this line item equally.
  final List<String> assignedMemberIds;

  @override
  List<Object?> get props => [itemId, name, totalMinorUnits, assignedMemberIds];
}

/// Complete itemized receipt payload used by `ItemizedReceiptSplitStrategy`.
final class ItemizedReceiptInput extends Equatable {
  /// Creates an [ItemizedReceiptInput].
  const new({
    required this.currency,
    required this.memberIds,
    required this.items,
    this.taxMinorUnits = 0,
    this.serviceChargeMinorUnits = 0,
    this.discountMinorUnits = 0,
  });

  /// Currency of all minor-unit fields in this receipt.
  final CurrencyCode currency;

  /// Ordered list of all participating member IDs.
  final List<String> memberIds;

  /// Extracted or manually entered line items.
  final List<ReceiptLineItemInput> items;

  /// Tax total in minor units.
  final int taxMinorUnits;

  /// Service charge total in minor units.
  final int serviceChargeMinorUnits;

  /// Discount amount in minor units (positive integer subtracted from total).
  final int discountMinorUnits;

  @override
  List<Object?> get props => [
    currency,
    memberIds,
    items,
    taxMinorUnits,
    serviceChargeMinorUnits,
    discountMinorUnits,
  ];
}
