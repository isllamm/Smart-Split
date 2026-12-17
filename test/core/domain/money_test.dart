import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';

void main() {
  group('Money', () {
    test('zero creates 0 minor units for currency', () {
      const money = Money.zero(CurrencyCode.egp);
      expect(money.minorUnits, 0);
      expect(money.isZero, isTrue);
      expect(money.isPositive, isFalse);
      expect(money.isNegative, isFalse);
    });

    test('fromMajor converts decimal amounts accurately into minor units', () {
      final amount = Money.fromMajor(125.75, CurrencyCode.egp);
      expect(amount.minorUnits, 12575);

      // Floating-point edge case: 19.99 * 100 = 1998.9999999999998 in IEEE-754
      final tricky = Money.fromMajor(19.99, CurrencyCode.usd);
      expect(tricky.minorUnits, 1999);
    });

    test('fromMajor rejects NaN and infinity', () {
      expect(
        () => Money.fromMajor(double.nan, CurrencyCode.egp),
        throwsArgumentError,
      );
      expect(
        () => Money.fromMajor(double.infinity, CurrencyCode.egp),
        throwsArgumentError,
      );
    });

    test('supports addition, subtraction, negation, and abs', () {
      const a = Money(minorUnits: 15000, currency: CurrencyCode.egp);
      const b = Money(minorUnits: 4550, currency: CurrencyCode.egp);

      expect((a + b).minorUnits, 19550);
      expect((a - b).minorUnits, 10450);
      expect((b - a).minorUnits, -10450);
      expect((-a).minorUnits, -15000);
      expect((-a).abs().minorUnits, 15000);
    });

    test('throws CurrencyMismatchException when mixing currencies', () {
      const egp = Money(minorUnits: 1000, currency: CurrencyCode.egp);
      const usd = Money(minorUnits: 1000, currency: CurrencyCode.usd);

      expect(() => egp + usd, throwsA(isA<CurrencyMismatchException>()));
      expect(() => egp - usd, throwsA(isA<CurrencyMismatchException>()));
      expect(
        () => egp.compareTo(usd),
        throwsA(isA<CurrencyMismatchException>()),
      );
    });

    test('formats amounts cleanly in English and Arabic', () {
      const amount = Money(minorUnits: 1234505, currency: CurrencyCode.egp);
      expect(amount.format(isArabic: false), '12,345.05 EGP');
      expect(amount.format(isArabic: true), '12,345.05 ج.م');

      const negative = Money(minorUnits: -509, currency: CurrencyCode.usd);
      expect(negative.format(isArabic: false), '-5.09 USD');
      expect(negative.format(isArabic: true), r'-5.09 $');
    });
  });

  group('CurrencyCode', () {
    test('fromCode resolves case-insensitively and throws on unknown', () {
      expect(CurrencyCode.fromCode('egp'), CurrencyCode.egp);
      expect(CurrencyCode.fromCode(' SAR '), CurrencyCode.sar);
      expect(() => CurrencyCode.fromCode('XYZ'), throwsArgumentError);
    });
  });
}
