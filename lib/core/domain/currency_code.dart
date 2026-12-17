/// Supported ISO 4217 currencies in Smart Split.
enum CurrencyCode {
  /// Egyptian Pound (100 piasters per unit).
  egp('EGP', 'ج.م', 2),

  /// US Dollar (100 cents per unit).
  usd('USD', r'$', 2),

  /// Saudi Riyal (100 halalas per unit).
  sar('SAR', 'ر.س', 2),

  /// UAE Dirham (100 fils per unit).
  aed('AED', 'د.إ', 2),

  /// Euro (100 cents per unit).
  eur('EUR', '€', 2);

  new(this.code, this.arabicSymbol, this.decimalDigits);

  /// Three-letter ISO 4217 currency code.
  final String code;

  /// Localized Arabic currency symbol.
  final String arabicSymbol;

  /// Number of minor decimal digits (e.g. `2` for 100 minor units per major).
  final int decimalDigits;

  /// Resolves a [CurrencyCode] from an ISO code string (case-insensitive).
  ///
  /// Throws an [ArgumentError] if [code] is not supported.
  static CurrencyCode fromCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final value in CurrencyCode.values) {
      if (value.code == normalized) {
        return value;
      }
    }
    throw ArgumentError.value(code, 'code', 'Unsupported currency code');
  }
}
