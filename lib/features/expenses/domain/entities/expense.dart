import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/sync_status.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_item.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';

/// Immutable domain entity representing a recorded group expense together with
/// its resolved per-member splits and optional itemized receipt lines.
final class Expense extends Equatable {
  /// Creates an [Expense].
  const new({
    required this.id,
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
    required this.items,
    required this.incurredAt,
    required this.updatedAt,
    this.merchantName,
    this.receiptImagePath,
    this.syncStatus = SyncStatus.pending,
  });

  /// Unique expense UUID v4.
  final String id;

  /// Parent group UUID.
  final String groupId;

  /// Expense title.
  final String title;

  /// Optional merchant name.
  final String? merchantName;

  /// Expense category.
  final ExpenseCategory category;

  /// Member ID who paid for the expense.
  final String paidByMemberId;

  /// Grand total paid.
  final Money totalAmount;

  /// Pre-tax subtotal.
  final Money subtotalAmount;

  /// Tax amount.
  final Money taxAmount;

  /// Service charge amount.
  final Money serviceAmount;

  /// Discount subtracted from the bill.
  final Money discountAmount;

  /// Split strategy used to compute [splits].
  final ExpenseSplitType splitType;

  /// Exact per-member owed allocations whose sum equals [totalAmount].
  final List<ExpenseSplitAllocation> splits;

  /// Optional itemized line items.
  final List<ExpenseItem> items;

  /// Optional local or remote receipt image path.
  final String? receiptImagePath;

  /// UTC timestamp when the expense was incurred.
  final DateTime incurredAt;

  /// UTC last update timestamp.
  final DateTime updatedAt;

  /// Local sync status.
  final SyncStatus syncStatus;

  @override
  List<Object?> get props => [
    id,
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
    updatedAt,
    syncStatus,
  ];
}
