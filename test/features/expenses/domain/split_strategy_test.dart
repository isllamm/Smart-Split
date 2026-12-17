import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';

void main() {
  group('EqualSplitStrategy', () {
    const strategy = EqualSplitStrategy();

    test('splits 100.00 EGP across 3 members with zero remainder lost', () {
      final result = strategy.calculate(
        totalAmount: const Money(minorUnits: 10000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1'),
          SplitParticipantInput(memberId: 'm2'),
          SplitParticipantInput(memberId: 'm3'),
        ],
      );

      final shares = (result as Success<List<ExpenseSplitAllocation>>).value;
      expect(shares.map((s) => s.amount.minorUnits), [3334, 3333, 3333]);
    });

    test('splits cleanly across 7 members and single member', () {
      final single = strategy.calculate(
        totalAmount: const Money(minorUnits: 500, currency: CurrencyCode.egp),
        participants: const [SplitParticipantInput(memberId: 'm1')],
      );
      expect(
        (single as Success<List<ExpenseSplitAllocation>>)
            .value
            .single
            .amount
            .minorUnits,
        500,
      );

      final seven = strategy.calculate(
        totalAmount: const Money(minorUnits: 1000, currency: CurrencyCode.egp),
        participants: [
          for (var i = 0; i < 7; i++) SplitParticipantInput(memberId: 'm$i'),
        ],
      );
      final sevenShares =
          (seven as Success<List<ExpenseSplitAllocation>>).value;
      expect(
        sevenShares.fold<int>(0, (sum, s) => sum + s.amount.minorUnits),
        1000,
      );
    });

    test('fails when participants are empty', () {
      final result = strategy.calculate(
        totalAmount: const Money(minorUnits: 1000, currency: CurrencyCode.egp),
        participants: const [],
      );
      expect(result, isA<Err<List<ExpenseSplitAllocation>>>());
    });
  });

  group('ExactAmountSplitStrategy', () {
    const strategy = ExactAmountSplitStrategy();

    test('succeeds when exact amounts match total', () {
      final result = strategy.calculate(
        totalAmount: const Money(minorUnits: 5000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1', exactMinorUnits: 3000),
          SplitParticipantInput(memberId: 'm2', exactMinorUnits: 2000),
        ],
      );

      final shares = (result as Success<List<ExpenseSplitAllocation>>).value;
      expect(shares[0].amount.minorUnits, 3000);
      expect(shares[1].amount.minorUnits, 2000);
    });

    test('returns ValidationFailure on mismatch or negative exact amount', () {
      final mismatch = strategy.calculate(
        totalAmount: const Money(minorUnits: 5000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1', exactMinorUnits: 3000),
          SplitParticipantInput(memberId: 'm2', exactMinorUnits: 1999),
        ],
      );
      expect(
        (mismatch as Err<List<ExpenseSplitAllocation>>).failure,
        isA<ValidationFailure>(),
      );

      final negative = strategy.calculate(
        totalAmount: const Money(minorUnits: 5000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1', exactMinorUnits: 5100),
          SplitParticipantInput(memberId: 'm2', exactMinorUnits: -100),
        ],
      );
      expect(negative, isA<Err<List<ExpenseSplitAllocation>>>());
    });
  });

  group('PercentageSplitStrategy', () {
    const strategy = PercentageSplitStrategy();

    test('splits using basis points summing to 10000', () {
      final result = strategy.calculate(
        totalAmount: const Money(minorUnits: 10000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1', percentageBasisPoints: 3334),
          SplitParticipantInput(memberId: 'm2', percentageBasisPoints: 3333),
          SplitParticipantInput(memberId: 'm3', percentageBasisPoints: 3333),
        ],
      );
      final shares = (result as Success<List<ExpenseSplitAllocation>>).value;
      expect(shares.fold<int>(0, (sum, s) => sum + s.amount.minorUnits), 10000);
    });

    test('fails when basis points do not sum to 10000', () {
      final result = strategy.calculate(
        totalAmount: const Money(minorUnits: 10000, currency: CurrencyCode.egp),
        participants: const [
          SplitParticipantInput(memberId: 'm1', percentageBasisPoints: 5000),
          SplitParticipantInput(memberId: 'm2', percentageBasisPoints: 4000),
        ],
      );
      expect(result, isA<Err<List<ExpenseSplitAllocation>>>());
    });
  });

  group('ItemizedReceiptSplitStrategy', () {
    const strategy = ItemizedReceiptSplitStrategy();

    test(
      'splits bilingual receipt with 14% VAT & 12% service proportionally',
      () {
        // Subtotal = 18000 + 16500 + 14500 + 22000 + 11500 = 82500
        // 14% VAT = 11550, 12% Service = 9900 -> Grand Total = 103950
        const input = ItemizedReceiptInput(
          currency: CurrencyCode.egp,
          memberIds: ['m1', 'm2', 'm3', 'm4'],
          items: [
            ReceiptLineItemInput(
              itemId: 'i1',
              name: 'طبق طعمية',
              totalMinorUnits: 18000,
              assignedMemberIds: ['m1', 'm2'],
            ),
            ReceiptLineItemInput(
              itemId: 'i2',
              name: 'Sausage Hawawshi',
              totalMinorUnits: 16500,
              assignedMemberIds: ['m2'],
            ),
            ReceiptLineItemInput(
              itemId: 'i3',
              name: 'طبق كشري زوبا',
              totalMinorUnits: 14500,
              assignedMemberIds: ['m3', 'm4'],
            ),
            ReceiptLineItemInput(
              itemId: 'i4',
              name: 'Fresh Mint Lemonade',
              totalMinorUnits: 22000,
              assignedMemberIds: ['m1', 'm2', 'm3', 'm4'],
            ),
            ReceiptLineItemInput(
              itemId: 'i5',
              name: 'أم علي فرن',
              totalMinorUnits: 11500,
              assignedMemberIds: ['m3', 'm4'],
            ),
          ],
          taxMinorUnits: 11550,
          serviceChargeMinorUnits: 9900,
        );

        final result = strategy.calculateFromReceipt(input);
        final shares = (result as Success<List<ExpenseSplitAllocation>>).value;

        expect(shares.length, 4);
        expect(shares.every((s) => s.amount.minorUnits >= 0), isTrue);
        expect(
          shares.fold<int>(0, (sum, s) => sum + s.amount.minorUnits),
          103950,
        );
      },
    );

    test('handles discount > tax + service while preserving exact total', () {
      const input = ItemizedReceiptInput(
        currency: CurrencyCode.egp,
        memberIds: ['m1', 'm2', 'm3'],
        items: [
          ReceiptLineItemInput(
            itemId: 'i1',
            name: 'Main Dish',
            totalMinorUnits: 10000,
            assignedMemberIds: ['m1', 'm2', 'm3'],
          ),
        ],
        taxMinorUnits: 500,
        serviceChargeMinorUnits: 500,
        discountMinorUnits: 3000, // Grand total = 10000 + 1000 - 3000 = 8000
      );

      final result = strategy.calculateFromReceipt(input);
      final shares = (result as Success<List<ExpenseSplitAllocation>>).value;
      expect(shares.fold<int>(0, (sum, s) => sum + s.amount.minorUnits), 8000);
    });

    test('rejects unassigned items or discount exceeding grand total', () {
      const unassigned = ItemizedReceiptInput(
        currency: CurrencyCode.egp,
        memberIds: ['m1', 'm2'],
        items: [
          ReceiptLineItemInput(
            itemId: 'i1',
            name: 'Tea',
            totalMinorUnits: 2000,
            assignedMemberIds: [],
          ),
        ],
      );
      expect(
        strategy.calculateFromReceipt(unassigned),
        isA<Err<List<ExpenseSplitAllocation>>>(),
      );

      const overDiscounted = ItemizedReceiptInput(
        currency: CurrencyCode.egp,
        memberIds: ['m1'],
        items: [
          ReceiptLineItemInput(
            itemId: 'i1',
            name: 'Coffee',
            totalMinorUnits: 5000,
            assignedMemberIds: ['m1'],
          ),
        ],
        discountMinorUnits: 6000,
      );
      expect(
        strategy.calculateFromReceipt(overDiscounted),
        isA<Err<List<ExpenseSplitAllocation>>>(),
      );
    });
  });
}
