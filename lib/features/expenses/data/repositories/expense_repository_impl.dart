import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/expenses_dao.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/data/mappers/expense_mapper.dart';
import 'package:smart_split/features/expenses/domain/entities/add_expense_draft.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_item.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:uuid/uuid.dart';

/// Offline-first Drift implementation of [ExpenseRepository].
final class ExpenseRepositoryImpl implements ExpenseRepository {
  /// Creates an [ExpenseRepositoryImpl].
  const new({required this._expensesDao, required this._uuid});

  final ExpensesDao _expensesDao;
  final Uuid _uuid;

  @override
  Stream<List<Expense>> watchGroupExpenses(String groupId) {
    return Rx.combineLatest3<
      List<ExpensesTableData>,
      List<ExpenseSplitsTableData>,
      List<ExpenseItemsTableData>,
      List<Expense>
    >(
      _expensesDao.watchGroupExpenses(groupId),
      _expensesDao.watchGroupExpenseSplits(groupId),
      _expensesDao.watchGroupExpenseItems(groupId),
      _combineExpenses,
    );
  }

  @override
  Stream<List<Expense>> watchAllActiveExpenses() {
    return Rx.combineLatest2<
      List<ExpensesTableData>,
      List<ExpenseSplitsTableData>,
      List<Expense>
    >(
      _expensesDao.watchAllActiveExpenses(),
      _expensesDao.watchAllActiveSplits(),
      (expenses, splits) => _combineExpenses(expenses, splits, const []),
    );
  }

  List<Expense> _combineExpenses(
    List<ExpensesTableData> expenses,
    List<ExpenseSplitsTableData> splits,
    List<ExpenseItemsTableData> items,
  ) {
    final splitsByExpense = <String, List<ExpenseSplitsTableData>>{};
    for (final split in splits) {
      splitsByExpense.putIfAbsent(split.expenseId, () => []).add(split);
    }

    final itemsByExpense = <String, List<ExpenseItemsTableData>>{};
    for (final item in items) {
      itemsByExpense.putIfAbsent(item.expenseId, () => []).add(item);
    }

    return expenses
        .map(
          (row) => ExpenseMapper.toDomain(
            row: row,
            splits: splitsByExpense[row.id] ?? const [],
            items: itemsByExpense[row.id] ?? const [],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Result<Expense>> addExpense(AddExpenseDraft draft) async {
    try {
      final now = DateTime.now().toUtc();
      final incurredAt = (draft.incurredAt ?? now).toUtc();
      final expenseId = _uuid.v4();
      final currency = draft.totalAmount.currency;

      final expenseCompanion = ExpensesTableCompanion.insert(
        id: expenseId,
        groupId: draft.groupId,
        title: draft.title,
        merchantName: Value(draft.merchantName),
        category: draft.category.name,
        paidByMemberId: draft.paidByMemberId,
        totalMinorUnits: draft.totalAmount.minorUnits,
        subtotalMinorUnits: draft.subtotalAmount.minorUnits,
        taxMinorUnits: Value(draft.taxAmount.minorUnits),
        serviceMinorUnits: Value(draft.serviceAmount.minorUnits),
        discountMinorUnits: Value(draft.discountAmount.minorUnits),
        currencyCode: currency.code,
        splitType: draft.splitType.name,
        receiptImagePath: Value(draft.receiptImagePath),
        incurredAt: incurredAt,
        updatedAt: now,
      );

      final splitCompanions = <ExpenseSplitsTableCompanion>[];
      final outboxSplits = <Map<String, Object?>>[];

      for (final split in draft.splits) {
        final splitId = _uuid.v4();
        splitCompanions.add(
          ExpenseSplitsTableCompanion.insert(
            id: splitId,
            expenseId: expenseId,
            memberId: split.memberId,
            owedMinorUnits: split.amount.minorUnits,
            updatedAt: now,
          ),
        );
        outboxSplits.add({
          'id': splitId,
          'member_id': split.memberId,
          'owed_minor_units': split.amount.minorUnits,
        });
      }

      final itemCompanions = <ExpenseItemsTableCompanion>[];
      final outboxItems = <Map<String, Object?>>[];
      final domainItems = <ExpenseItem>[];
      for (final item in draft.items) {
        final itemId = _uuid.v4();
        final assignedJson = jsonEncode(item.assignedMemberIds);
        itemCompanions.add(
          ExpenseItemsTableCompanion.insert(
            id: itemId,
            expenseId: expenseId,
            name: item.name,
            quantity: Value(item.quantity),
            unitPriceMinorUnits: item.unitPriceMinorUnits,
            totalPriceMinorUnits: item.totalPriceMinorUnits,
            assignedMemberIdsJson: assignedJson,
            updatedAt: now,
          ),
        );
        outboxItems.add({
          'id': itemId,
          'expense_id': expenseId,
          'name': item.name,
          'quantity': item.quantity,
          'unit_price_minor_units': item.unitPriceMinorUnits,
          'total_price_minor_units': item.totalPriceMinorUnits,
          'assigned_member_ids_json': item.assignedMemberIds,
          'updated_at': now.toIso8601String(),
        });
        domainItems.add(
          ExpenseMapper.itemToDomain(
            ExpenseItemsTableData(
              id: itemId,
              expenseId: expenseId,
              name: item.name,
              quantity: item.quantity,
              unitPriceMinorUnits: item.unitPriceMinorUnits,
              totalPriceMinorUnits: item.totalPriceMinorUnits,
              assignedMemberIdsJson: assignedJson,
              updatedAt: now,
            ),
            currency,
          ),
        );
      }

      final outboxEntry = SyncOutboxTableCompanion.insert(
        id: _uuid.v4(),
        entityType: 'expenses',
        entityId: expenseId,
        operation: 'upsert',
        payloadJson: jsonEncode({
          'id': expenseId,
          'group_id': draft.groupId,
          'title': draft.title,
          'merchant_name': draft.merchantName,
          'category': draft.category.name,
          'paid_by_member_id': draft.paidByMemberId,
          'total_minor_units': draft.totalAmount.minorUnits,
          'subtotal_minor_units': draft.subtotalAmount.minorUnits,
          'tax_minor_units': draft.taxAmount.minorUnits,
          'service_minor_units': draft.serviceAmount.minorUnits,
          'discount_minor_units': draft.discountAmount.minorUnits,
          'currency_code': currency.code,
          'split_type': draft.splitType.name,
          'receipt_image_path': draft.receiptImagePath,
          'splits': outboxSplits,
          'items': outboxItems,
          'incurred_at': incurredAt.toIso8601String(),
          'updated_at': now.toIso8601String(),
        }),
        idempotencyKey: _uuid.v4(),
        createdAt: now,
      );

      await _expensesDao.insertExpenseWithSplitsAndOutbox(
        expense: expenseCompanion,
        splits: splitCompanions,
        items: itemCompanions,
        outboxEntry: outboxEntry,
      );

      return Success(
        Expense(
          id: expenseId,
          groupId: draft.groupId,
          title: draft.title,
          merchantName: draft.merchantName,
          category: draft.category,
          paidByMemberId: draft.paidByMemberId,
          totalAmount: draft.totalAmount,
          subtotalAmount: draft.subtotalAmount,
          taxAmount: draft.taxAmount,
          serviceAmount: draft.serviceAmount,
          discountAmount: draft.discountAmount,
          splitType: draft.splitType,
          splits: draft.splits,
          items: domainItems,
          receiptImagePath: draft.receiptImagePath,
          incurredAt: incurredAt,
          updatedAt: now,
        ),
      );
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to save expense: $error'));
    }
  }

  @override
  Future<Result<void>> softDeleteExpense(String expenseId) async {
    try {
      final deletedAt = DateTime.now().toUtc();
      await _expensesDao.softDeleteExpenseWithOutbox(
        expenseId: expenseId,
        deletedAt: deletedAt,
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: _uuid.v4(),
          entityType: 'expenses',
          entityId: expenseId,
          operation: 'delete',
          payloadJson: jsonEncode({
            'id': expenseId,
            'deleted_at': deletedAt.toIso8601String(),
          }),
          idempotencyKey: _uuid.v4(),
          createdAt: deletedAt,
        ),
      );
      return const Success(null);
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to delete expense: $error'));
    }
  }
}
