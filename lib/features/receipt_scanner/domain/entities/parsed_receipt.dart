import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';

/// Immutable domain entity representing a parsed receipt returned by Gemini 4
/// Hydrogen or the deterministic bilingual demo fixture.
final class ParsedReceipt extends Equatable {
  /// Creates a [ParsedReceipt].
  const new({
    required this.merchantName,
    required this.currency,
    required this.items,
    required this.subtotalMinorUnits,
    required this.taxMinorUnits,
    required this.serviceChargeMinorUnits,
    required this.discountMinorUnits,
    required this.grandTotalMinorUnits,
    required this.confidenceScore,
    this.receiptDate,
    this.warnings = const [],
    this.isDemoFixture = false,
  });

  /// Extracted merchant or restaurant name.
  final String merchantName;

  /// Optional ISO receipt date (`YYYY-MM-DD`).
  final String? receiptDate;

  /// Detected or fallback currency.
  final CurrencyCode currency;

  /// Extracted line items.
  final List<ParsedReceiptItem> items;

  /// OCR-reported pre-tax subtotal in minor units.
  final int subtotalMinorUnits;

  /// Tax/VAT amount in minor units.
  final int taxMinorUnits;

  /// Service charge in minor units.
  final int serviceChargeMinorUnits;

  /// Discount amount in minor units.
  final int discountMinorUnits;

  /// OCR-reported grand total in minor units.
  final int grandTotalMinorUnits;

  /// Extraction confidence between `0.0` and `1.0`.
  final double confidenceScore;

  /// Optional warnings emitted by the AI parser.
  final List<String> warnings;

  /// Whether this receipt came from the offline demo fixture.
  final bool isDemoFixture;

  /// Live sum of all line items' `totalPriceMinorUnits`.
  int get itemsSubtotalMinorUnits =>
      items.fold<int>(0, (sum, item) => sum + item.totalPriceMinorUnits);

  /// `true` when extracted line item totals differ from reported subtotal.
  bool get hasSubtotalMismatch => itemsSubtotalMinorUnits != subtotalMinorUnits;

  @override
  List<Object?> get props => [
    merchantName,
    receiptDate,
    currency,
    items,
    subtotalMinorUnits,
    taxMinorUnits,
    serviceChargeMinorUnits,
    discountMinorUnits,
    grandTotalMinorUnits,
    confidenceScore,
    warnings,
    isDemoFixture,
  ];
}
