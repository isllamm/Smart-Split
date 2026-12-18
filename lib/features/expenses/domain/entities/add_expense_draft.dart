import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';

/// Input draft for persisting a new line item into an expense.
final class ExpenseItemDraft extends Equatable {
  /// Creates an [ExpenseItemDraft].
  const new({
    required this.name,
    required this.quantity,
    required this.unitPriceMinorUnits,
    required this.totalPriceMinorUnits,
    required this.assignedMemberIds,
  });

  /// Item name.
  final String name;

  /// Quantity.
  final int quantity;

  /// Unit price in minor units.
  final int unitPriceMinorUnits;

  /// Total line price in minor units.
  final int totalPriceMinorUnits;

  /// Assigned member IDs.
  final List<String> assignedMemberIds;

  @override
  List<Object?> get props => [
    name,
    quantity,
    unitPriceMinorUnits,
    totalPriceMinorUnits,
    assignedMemberIds,
  ];
}

/// Complete domain payload passed to `ExpenseRepository.addExpense`.
final class AddExpenseDraft extends Equatable {
  /// Creates an [AddExpenseDraft].
  const new({
    required this.groupId,
    required this.title,
    required this.category,
    required this.paidByMemberId,
    required this.totalAmount,
    required this.subtotalAmount,
    required this.taxAmount,
    required this.serviceAmount,
    required this.discountAmount,
    required this.splitType,
    required this.splits,
    this.items = const [],
    this.merchantName,
    this.receiptImagePath,
    this.incurredAt,
  });

  /// Target group UUID.
  final String groupId;

  /// Expense title.
  final String title;

  /// Optional merchant name.
  final String? merchantName;

  /// Expense category.
  final ExpenseCategory category;

  /// Payer member ID.
  final String paidByMemberId;

  /// Grand total.
  final Money totalAmount;

  /// Pre-tax subtotal.
  final Money subtotalAmount;

  /// Tax amount.
  final Money taxAmount;

  /// Service charge amount.
  final Money serviceAmount;

  /// Discount amount.
  final Money discountAmount;

  /// Split mode.
  final ExpenseSplitType splitType;

  /// Verified per-member owed allocations.
  final List<ExpenseSplitAllocation> splits;

  /// Optional itemized line items.
  final List<ExpenseItemDraft> items;

  /// Optional receipt image path.
  final String? receiptImagePath;

  /// Optional occurrence timestamp (defaults to UTC now when `null`).
  final DateTime? incurredAt;

  @override
  List<Object?> get props => [
    groupId,
    title,
    merchantName,
    category,
    paidByMemberId,
    totalAmount,
    subtotalAmount,
    taxAmount,
    serviceAmount,
    discountAmount,
    splitType,
    splits,
    items,
    receiptImagePath,
    incurredAt,
  ];
}
