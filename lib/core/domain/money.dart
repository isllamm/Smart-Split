import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';

/// Thrown when an arithmetic operation attempts to combine two different
/// [CurrencyCode] values.
final class CurrencyMismatchException implements Exception {
  /// Creates a [CurrencyMismatchException] for [expected] vs [actual].
  const new({required this.expected, required this.actual});

  /// Expected currency code.
  final CurrencyCode expected;

  /// Actual conflicting currency code.
  final CurrencyCode actual;

  @override
  String toString() =>
      'CurrencyMismatchException: '
      'expected ${expected.code}, got ${actual.code}';
}

/// Immutable monetary value represented strictly in integer minor units
/// (e.g. piasters or cents) to eliminate floating-point rounding drift.
final class Money extends Equatable implements Comparable<Money> {
  /// Creates a [Money] instance from exact [minorUnits] and [currency].
  const new({required this.minorUnits, required this.currency});

  /// Creates a zero-valued [Money] instance for [currency].
  const new zero(this.currency) : minorUnits = 0;

  /// Parses a major-unit decimal value (such as user input) into exact
  /// [minorUnits] once at the input boundary.
  factory fromMajor(double amount, CurrencyCode currency) {
    if (amount.isNaN || amount.isInfinite) {
      throw ArgumentError.value(amount, 'amount', 'Amount must be finite');
    }
    final scale = _pow10(currency.decimalDigits);
    return Money(minorUnits: (amount * scale).round(), currency: currency);
  }

  /// Exact integer value in minor units (e.g. `10050` = `100.50`).
  final int minorUnits;

  /// Currency of this monetary value.
  final CurrencyCode currency;

  /// Whether [minorUnits] is exactly zero.
  bool get isZero => minorUnits == 0;

  /// Whether [minorUnits] is strictly greater than zero.
  bool get isPositive => minorUnits > 0;

  /// Whether [minorUnits] is strictly less than zero.
  bool get isNegative => minorUnits < 0;

  /// Returns the absolute value of this [Money] amount.
  Money abs() => minorUnits < 0
      ? Money(minorUnits: -minorUnits, currency: currency)
      : this;

  /// Negates this [Money] amount.
  Money operator -() => Money(minorUnits: -minorUnits, currency: currency);

  /// Adds [other] to this [Money] amount.
  ///
  /// Throws [CurrencyMismatchException] if currencies differ.
  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits: minorUnits + other.minorUnits, currency: currency);
  }

  /// Subtracts [other] from this [Money] amount.
  ///
  /// Throws [CurrencyMismatchException] if currencies differ.
  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits: minorUnits - other.minorUnits, currency: currency);
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  /// Formats this amount using integer division and modulo arithmetic.
  String format({required bool isArabic}) {
    final scale = _pow10(currency.decimalDigits);
    final absMinor = minorUnits.abs();
    final major = absMinor ~/ scale;
    final minor = absMinor % scale;
    final groupedMajor = _groupThousands(major.toString());
    final minorPart = minor.toString().padLeft(currency.decimalDigits, '0');
    final sign = minorUnits < 0 ? '-' : '';
    final symbol = isArabic ? currency.arabicSymbol : currency.code;
    return '$sign$groupedMajor.$minorPart $symbol';
  }

  void _assertSameCurrency(Money other) {
    if (currency != other.currency) {
      throw CurrencyMismatchException(
        expected: currency,
        actual: other.currency,
      );
    }
  }

  static int _pow10(int exponent) {
    var result = 1;
    for (var i = 0; i < exponent; i++) {
      result *= 10;
    }
    return result;
  }

  static String _groupThousands(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  List<Object?> get props => [minorUnits, currency];
}
