import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/utils/largest_remainder_allocator.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';

/// Polymorphic contract for calculating expense shares (Open/Closed Principle).
///
/// Every implementation guarantees:
/// - All returned allocations are non-negative (`minorUnits >= 0`).
/// - The sum of allocated minor units equals `totalAmount.minorUnits`.
abstract interface class SplitStrategy {
  /// Splits [totalAmount] across [participants].
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  });
}

/// Splits an expense equally across all participants using the Largest
/// Remainder Method so zero minor units are lost.
final class EqualSplitStrategy implements SplitStrategy {
  /// Creates an [EqualSplitStrategy].
  const new();

  @override
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  }) {
    final validation = _validateCommon(totalAmount, participants);
    if (validation != null) {
      return Err(validation);
    }

    final weights = List<int>.filled(participants.length, 1);
    final shares = LargestRemainderAllocator.allocate(
      totalMinorUnits: totalAmount.minorUnits,
      weights: weights,
    );

    return Success([
      for (var i = 0; i < participants.length; i++)
        ExpenseSplitAllocation(
          memberId: participants[i].memberId,
          amount: Money(minorUnits: shares[i], currency: totalAmount.currency),
        ),
    ]);
  }
}

/// Splits an expense by explicit exact minor-unit amounts per participant.
final class ExactAmountSplitStrategy implements SplitStrategy {
  /// Creates an [ExactAmountSplitStrategy].
  const new();

  @override
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  }) {
    final validation = _validateCommon(totalAmount, participants);
    if (validation != null) {
      return Err(validation);
    }

    var sumExact = 0;
    final allocations = <ExpenseSplitAllocation>[];

    for (final participant in participants) {
      final exact = participant.exactMinorUnits;
      if (exact == null || exact < 0) {
        return const Err(
          ValidationFailure(
            'Every participant must have a non-negative exact amount.',
            code: 'invalid_exact_amount',
          ),
        );
      }
      sumExact += exact;
      allocations.add(
        ExpenseSplitAllocation(
          memberId: participant.memberId,
          amount: Money(minorUnits: exact, currency: totalAmount.currency),
        ),
      );
    }

    if (sumExact != totalAmount.minorUnits) {
      return Err(
        ValidationFailure(
          'Exact split sum ($sumExact) does not match total '
          '(${totalAmount.minorUnits}).',
          code: 'exact_sum_mismatch',
        ),
      );
    }

    return Success(allocations);
  }
}

/// Splits an expense using percentage weights expressed in basis points
/// (`10000` = `100.00%`).
final class PercentageSplitStrategy implements SplitStrategy {
  /// Creates a [PercentageSplitStrategy].
  const new();

  /// Total basis points required for a valid 100% split.
  static const int totalBasisPoints = 10000;

  @override
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  }) {
    final validation = _validateCommon(totalAmount, participants);
    if (validation != null) {
      return Err(validation);
    }

    final weights = <int>[];
    var sumBp = 0;
    for (final participant in participants) {
      final bp = participant.percentageBasisPoints;
      if (bp == null || bp < 0) {
        return const Err(
          ValidationFailure(
            'Every participant must have a non-negative basis-point share.',
            code: 'invalid_percentage',
          ),
        );
      }
      weights.add(bp);
      sumBp += bp;
    }

    if (sumBp != totalBasisPoints) {
      return Err(
        ValidationFailure(
          'Percentages must sum to 100.00% ($totalBasisPoints bp), got $sumBp.',
          code: 'percentage_sum_mismatch',
        ),
      );
    }

    final shares = LargestRemainderAllocator.allocate(
      totalMinorUnits: totalAmount.minorUnits,
      weights: weights,
    );

    return Success([
      for (var i = 0; i < participants.length; i++)
        ExpenseSplitAllocation(
          memberId: participants[i].memberId,
          amount: Money(minorUnits: shares[i], currency: totalAmount.currency),
        ),
    ]);
  }
}

/// Splits an itemized receipt by assigning each line item equally among its
/// assignees and distributing tax, service charge, and discounts proportionally
/// to each member's pre-tax subtotal using the Largest Remainder Method.
final class ItemizedReceiptSplitStrategy implements SplitStrategy {
  /// Creates an [ItemizedReceiptSplitStrategy].
  const new();

  @override
  Result<List<ExpenseSplitAllocation>> calculate({
    required Money totalAmount,
    required List<SplitParticipantInput> participants,
  }) {
    return const EqualSplitStrategy().calculate(
      totalAmount: totalAmount,
      participants: participants,
    );
  }

  /// Calculates final per-member shares from an [ItemizedReceiptInput].
  Result<List<ExpenseSplitAllocation>> calculateFromReceipt(
    ItemizedReceiptInput input,
  ) {
    if (input.memberIds.isEmpty) {
      return const Err(
        ValidationFailure(
          'At least one member is required to split a receipt.',
          code: 'empty_members',
        ),
      );
    }
    if (input.items.isEmpty) {
      return const Err(
        ValidationFailure(
          'Receipt must contain at least one line item.',
          code: 'empty_items',
        ),
      );
    }
    if (input.taxMinorUnits < 0 ||
        input.serviceChargeMinorUnits < 0 ||
        input.discountMinorUnits < 0) {
      return const Err(
        ValidationFailure(
          'Tax, service charge, and discount values must be non-negative.',
          code: 'negative_receipt_adjustment',
        ),
      );
    }

    final uniqueMembers = <String>[];
    final seenMembers = <String>{};
    for (final memberId in input.memberIds) {
      if (seenMembers.add(memberId)) {
        uniqueMembers.add(memberId);
      }
    }

    final subtotals = <String, int>{
      for (final memberId in uniqueMembers) memberId: 0,
    };
    var subtotalTotal = 0;

    for (final item in input.items) {
      if (item.totalMinorUnits < 0) {
        return Err(
          ValidationFailure(
            'Item "${item.name}" has a negative price.',
            code: 'negative_item_price',
          ),
        );
      }
      final validAssignees = item.assignedMemberIds
          .where(seenMembers.contains)
          .toSet()
          .toList(growable: false);
      if (validAssignees.isEmpty) {
        return Err(
          ValidationFailure(
            'Item "${item.name}" must be assigned to at least one member.',
            code: 'unassigned_item',
          ),
        );
      }

      subtotalTotal += item.totalMinorUnits;
      final itemShares = LargestRemainderAllocator.allocate(
        totalMinorUnits: item.totalMinorUnits,
        weights: List<int>.filled(validAssignees.length, 1),
      );
      for (var i = 0; i < validAssignees.length; i++) {
        final memberId = validAssignees[i];
        subtotals[memberId] = (subtotals[memberId] ?? 0) + itemShares[i];
      }
    }

    final grandTotal =
        subtotalTotal +
        input.taxMinorUnits +
        input.serviceChargeMinorUnits -
        input.discountMinorUnits;

    if (grandTotal < 0) {
      return const Err(
        ValidationFailure(
          'Discount exceeds receipt subtotal plus tax and service charges.',
          code: 'discount_exceeds_total',
        ),
      );
    }

    if (subtotalTotal == 0) {
      // Edge case: all line items were 0-priced while tax/service > 0.
      final fallbackShares = LargestRemainderAllocator.allocate(
        totalMinorUnits: grandTotal,
        weights: List<int>.filled(uniqueMembers.length, 1),
      );
      return Success([
        for (var i = 0; i < uniqueMembers.length; i++)
          ExpenseSplitAllocation(
            memberId: uniqueMembers[i],
            amount: Money(
              minorUnits: fallbackShares[i],
              currency: input.currency,
            ),
          ),
      ]);
    }

    // Allocating grandTotal directly by member subtotals keeps every member
    // share >= 0 even when discountMinorUnits > tax + service, while preserving
    // exact proportionality and sum(shares) == grandTotal.
    final weights = [
      for (final memberId in uniqueMembers) subtotals[memberId] ?? 0,
    ];
    final finalShares = LargestRemainderAllocator.allocate(
      totalMinorUnits: grandTotal,
      weights: weights,
    );

    return Success([
      for (var i = 0; i < uniqueMembers.length; i++)
        ExpenseSplitAllocation(
          memberId: uniqueMembers[i],
          amount: Money(minorUnits: finalShares[i], currency: input.currency),
        ),
    ]);
  }
}

ValidationFailure? _validateCommon(
  Money totalAmount,
  List<SplitParticipantInput> participants,
) {
  if (totalAmount.isNegative) {
    return const ValidationFailure(
      'Expense total amount cannot be negative.',
      code: 'negative_total',
    );
  }
  if (participants.isEmpty) {
    return const ValidationFailure(
      'At least one participant is required.',
      code: 'empty_participants',
    );
  }
  final uniqueIds = <String>{};
  for (final participant in participants) {
    if (!uniqueIds.add(participant.memberId)) {
      return ValidationFailure(
        'Duplicate participant ID: ${participant.memberId}',
        code: 'duplicate_participant',
      );
    }
  }
  return null;
}
