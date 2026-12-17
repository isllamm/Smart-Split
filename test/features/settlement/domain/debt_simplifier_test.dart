import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';

void main() {
  group('DebtSimplifier', () {
    const simplifier = DebtSimplifier();

    test('returns empty transfers for empty or all-zero balances', () {
      expect(
        (simplifier.simplify(
          const [],
        ) as Success<List<SimplifiedTransfer>>).value,
        isEmpty,
      );

      final zeros = simplifier.simplify(const [
        MemberNetBalance(
          memberId: 'A',
          netBalance: Money.zero(CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'B',
          netBalance: Money.zero(CurrencyCode.egp),
        ),
      ]);
      expect((zeros as Success<List<SimplifiedTransfer>>).value, isEmpty);
    });

    test('simplifies transitive chain A->B->C into single transfer A->C', () {
      // A net -500, B net 0, C net +500
      final result = simplifier.simplify(const [
        MemberNetBalance(
          memberId: 'A',
          netBalance: Money(minorUnits: -500, currency: CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'B',
          netBalance: Money.zero(CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'C',
          netBalance: Money(minorUnits: 500, currency: CurrencyCode.egp),
        ),
      ]);

      final transfers = (result as Success<List<SimplifiedTransfer>>).value;
      expect(transfers, const [
        SimplifiedTransfer(
          fromMemberId: 'A',
          toMemberId: 'C',
          amount: Money(minorUnits: 500, currency: CurrencyCode.egp),
        ),
      ]);
    });

    test(
      'simplifies 5-member complex graph to <= 4 transfers conserving nets',
      () {
        const balances = [
          MemberNetBalance(
            memberId: 'm1',
            netBalance: Money(minorUnits: 12000, currency: CurrencyCode.egp),
          ),
          MemberNetBalance(
            memberId: 'm2',
            netBalance: Money(minorUnits: 8500, currency: CurrencyCode.egp),
          ),
          MemberNetBalance(
            memberId: 'm3',
            netBalance: Money(minorUnits: -9000, currency: CurrencyCode.egp),
          ),
          MemberNetBalance(
            memberId: 'm4',
            netBalance: Money(minorUnits: -7000, currency: CurrencyCode.egp),
          ),
          MemberNetBalance(
            memberId: 'm5',
            netBalance: Money(minorUnits: -4500, currency: CurrencyCode.egp),
          ),
        ];

        final result = simplifier.simplify(balances);
        final transfers = (result as Success<List<SimplifiedTransfer>>).value;

        expect(transfers.length, lessThanOrEqualTo(4));
        expect(transfers.every((t) => t.amount.isPositive), isTrue);

        // Verify exact net balance conservation for every member.
        final reconstructed = <String, int>{
          for (final b in balances) b.memberId: 0,
        };
        for (final t in transfers) {
          reconstructed[t.fromMemberId] =
              reconstructed[t.fromMemberId]! - t.amount.minorUnits;
          reconstructed[t.toMemberId] =
              reconstructed[t.toMemberId]! + t.amount.minorUnits;
        }
        for (final b in balances) {
          expect(reconstructed[b.memberId], b.netBalance.minorUnits);
        }
      },
    );

    test('rejects unbalanced ledger or mismatched currencies', () {
      final unbalanced = simplifier.simplify(const [
        MemberNetBalance(
          memberId: 'A',
          netBalance: Money(minorUnits: 500, currency: CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'B',
          netBalance: Money(minorUnits: -400, currency: CurrencyCode.egp),
        ),
      ]);
      expect(
        (unbalanced as Err<List<SimplifiedTransfer>>).failure,
        isA<ValidationFailure>(),
      );

      final mismatched = simplifier.simplify(const [
        MemberNetBalance(
          memberId: 'A',
          netBalance: Money(minorUnits: 500, currency: CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'B',
          netBalance: Money(minorUnits: -500, currency: CurrencyCode.usd),
        ),
      ]);
      expect(mismatched, isA<Err<List<SimplifiedTransfer>>>());
    });
  });
}
