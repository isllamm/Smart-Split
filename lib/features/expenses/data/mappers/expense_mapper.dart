import 'dart:convert';

import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/sync_status.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_item.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';

/// Maps Drift expense, split, and line-item rows into domain entities.
abstract final class ExpenseMapper {
  /// Converts a [ExpensesTableData] row with its [splits] and [items] into
  /// a domain [Expense].
  static Expense toDomain({
    required ExpensesTableData row,
    required List<ExpenseSplitsTableData> splits,
    required List<ExpenseItemsTableData> items,
  }) {
    final currency = CurrencyCode.fromCode(row.currencyCode);
    return Expense(
      id: row.id,
      groupId: row.groupId,
      title: row.title,
      merchantName: row.merchantName,
      category: ExpenseCategory.fromName(row.category),
      paidByMemberId: row.paidByMemberId,
      totalAmount: Money(minorUnits: row.totalMinorUnits, currency: currency),
      subtotalAmount: Money(
        minorUnits: row.subtotalMinorUnits,
        currency: currency,
      ),
      taxAmount: Money(minorUnits: row.taxMinorUnits, currency: currency),
      serviceAmount: Money(
        minorUnits: row.serviceMinorUnits,
        currency: currency,
      ),
      discountAmount: Money(
        minorUnits: row.discountMinorUnits,
        currency: currency,
      ),
      splitType: ExpenseSplitType.fromName(row.splitType),
      splits: [
        for (final split in splits)
          ExpenseSplitAllocation(
            memberId: split.memberId,
            amount: Money(minorUnits: split.owedMinorUnits, currency: currency),
          ),
      ],
      items: [for (final item in items) itemToDomain(item, currency)],
      receiptImagePath: row.receiptImagePath,
      incurredAt: row.incurredAt,
      updatedAt: row.updatedAt,
      syncStatus: SyncStatus.fromName(row.syncStatus),
    );
  }

  /// Converts an [ExpenseItemsTableData] row into an [ExpenseItem].
  static ExpenseItem itemToDomain(
    ExpenseItemsTableData row,
    CurrencyCode currency,
  ) {
    final decoded = jsonDecode(row.assignedMemberIdsJson) as List<dynamic>;
    return ExpenseItem(
      id: row.id,
      expenseId: row.expenseId,
      name: row.name,
      quantity: row.quantity,
      unitPrice: Money(minorUnits: row.unitPriceMinorUnits, currency: currency),
      totalPrice: Money(
        minorUnits: row.totalPriceMinorUnits,
        currency: currency,
      ),
      assignedMemberIds: decoded.map((e) => e.toString()).toList(),
      updatedAt: row.updatedAt,
    );
  }
}
