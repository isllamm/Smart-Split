import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/expenses/domain/entities/add_expense_draft.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';

/// Input parameters for [CommitSplitReceiptUseCase].
final class CommitSplitReceiptParams extends Equatable {
  /// Creates [CommitSplitReceiptParams].
  const new({
    required this.groupId,
    required this.merchantName,
    required this.paidByMemberId,
    required this.currency,
    required this.memberIds,
    required this.items,
    required this.taxMinorUnits,
    required this.serviceChargeMinorUnits,
    required this.discountMinorUnits,
    this.receiptImagePath,
    this.incurredAt,
  });

  /// Target group UUID.
  final String groupId;

  /// Merchant or receipt title.
  final String merchantName;

  /// Member ID who paid the bill.
  final String paidByMemberId;

  /// Currency of all minor-unit fields.
  final CurrencyCode currency;

  /// Ordered member IDs participating in the group.
  final List<String> memberIds;

  /// Assigned receipt line items.
  final List<ReceiptLineItemInput> items;

  /// Tax/VAT minor units to include.
  final int taxMinorUnits;

  /// Service charge minor units to include.
  final int serviceChargeMinorUnits;

  /// Discount minor units to subtract.
  final int discountMinorUnits;

  /// Optional local receipt image path.
  final String? receiptImagePath;

  /// Optional occurrence timestamp.
  final DateTime? incurredAt;

  @override
  List<Object?> get props => [
    groupId,
    merchantName,
    paidByMemberId,
    currency,
    memberIds,
    items,
    taxMinorUnits,
    serviceChargeMinorUnits,
    discountMinorUnits,
    receiptImagePath,
    incurredAt,
  ];
}

/// Validates itemized receipt assignments via [ItemizedReceiptSplitStrategy],
/// verifies exact conservation of minor units, and commits atomically via
/// [ExpenseRepository].
class CommitSplitReceiptUseCase
    implements UseCase<Expense, CommitSplitReceiptParams> {
  /// Creates a [CommitSplitReceiptUseCase].
  const new({
    required this._expenseRepository,
    required this._itemizedStrategy,
  });

  final ExpenseRepository _expenseRepository;
  final ItemizedReceiptSplitStrategy _itemizedStrategy;

  @override
  Future<Result<Expense>> call(CommitSplitReceiptParams params) {
    final title = params.merchantName.trim();
    if (title.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Merchant name cannot be empty.',
            code: 'empty_merchant_name',
          ),
        ),
      );
    }

    final splitResult = _itemizedStrategy.calculateFromReceipt(
      ItemizedReceiptInput(
        currency: params.currency,
        memberIds: params.memberIds,
        items: params.items,
        taxMinorUnits: params.taxMinorUnits,
        serviceChargeMinorUnits: params.serviceChargeMinorUnits,
        discountMinorUnits: params.discountMinorUnits,
      ),
    );

    return switch (splitResult) {
      Err<List<ExpenseSplitAllocation>>(:final failure) => Future.syncValue(
        Err(failure),
      ),
      Success<List<ExpenseSplitAllocation>>(:final value) => _persistReceipt(
        params: params,
        title: title,
        allocations: value,
      ),
    };
  }

  Future<Result<Expense>> _persistReceipt({
    required CommitSplitReceiptParams params,
    required String title,
    required List<ExpenseSplitAllocation> allocations,
  }) {
    final subtotal = params.items.fold<int>(
      0,
      (sum, item) => sum + item.totalMinorUnits,
    );
    final grandTotal =
        subtotal +
        params.taxMinorUnits +
        params.serviceChargeMinorUnits -
        params.discountMinorUnits;

    final itemDrafts = [
      for (final item in params.items)
        ExpenseItemDraft(
          name: item.name,
          quantity: 1,
          unitPriceMinorUnits: item.totalMinorUnits,
          totalPriceMinorUnits: item.totalMinorUnits,
          assignedMemberIds: item.assignedMemberIds,
        ),
    ];

    return _expenseRepository.addExpense(
      AddExpenseDraft(
        groupId: params.groupId,
        title: title,
        merchantName: title,
        category: ExpenseCategory.food,
        paidByMemberId: params.paidByMemberId,
        totalAmount: Money(minorUnits: grandTotal, currency: params.currency),
        subtotalAmount: Money(minorUnits: subtotal, currency: params.currency),
        taxAmount: Money(
          minorUnits: params.taxMinorUnits,
          currency: params.currency,
        ),
        serviceAmount: Money(
          minorUnits: params.serviceChargeMinorUnits,
          currency: params.currency,
        ),
        discountAmount: Money(
          minorUnits: params.discountMinorUnits,
          currency: params.currency,
        ),
        splitType: ExpenseSplitType.itemized,
        splits: allocations,
        items: itemDrafts,
        receiptImagePath: params.receiptImagePath,
        incurredAt: params.incurredAt,
      ),
    );
  }
}
