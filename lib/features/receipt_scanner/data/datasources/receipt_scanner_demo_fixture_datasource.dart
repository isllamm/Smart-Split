import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:uuid/uuid.dart';

/// Deterministic bilingual demo receipt matching Prototype Screen 3
/// (`Zooba Zamalek` / `زوبا الزمالك`), enabling full offline evaluation of the
/// Interactive Split Canvas without requiring a live Gemini API key.
class ReceiptScannerDemoFixtureDataSource {
  /// Creates a [ReceiptScannerDemoFixtureDataSource].
  const new(this._uuid);

  final Uuid _uuid;

  /// Returns the bilingual Zooba Zamalek receipt fixture.
  ParsedReceipt loadSample({
    required CurrencyCode defaultCurrency,
    required bool isArabic,
  }) {
    final items = isArabic
        ? [
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'طبق طعمية (×٢)',
              quantity: 2,
              unitPriceMinorUnits: 9000,
              totalPriceMinorUnits: 18000,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'حواوشي سجق',
              quantity: 1,
              unitPriceMinorUnits: 16500,
              totalPriceMinorUnits: 16500,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'طبق كشري زوبا',
              quantity: 1,
              unitPriceMinorUnits: 14500,
              totalPriceMinorUnits: 14500,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'ليمون بالنعناع (×٤)',
              quantity: 4,
              unitPriceMinorUnits: 5500,
              totalPriceMinorUnits: 22000,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'أم علي فرن',
              quantity: 1,
              unitPriceMinorUnits: 11500,
              totalPriceMinorUnits: 11500,
            ),
          ]
        : [
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'Taameya Platter (x2)',
              quantity: 2,
              unitPriceMinorUnits: 9000,
              totalPriceMinorUnits: 18000,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'Sausage Hawawshi',
              quantity: 1,
              unitPriceMinorUnits: 16500,
              totalPriceMinorUnits: 16500,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'Zooba Koshary Bowl',
              quantity: 1,
              unitPriceMinorUnits: 14500,
              totalPriceMinorUnits: 14500,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'Fresh Mint Lemonade (x4)',
              quantity: 4,
              unitPriceMinorUnits: 5500,
              totalPriceMinorUnits: 22000,
            ),
            ParsedReceiptItem(
              id: _uuid.v4(),
              name: 'Baked Om Ali',
              quantity: 1,
              unitPriceMinorUnits: 11500,
              totalPriceMinorUnits: 11500,
            ),
          ];

    return ParsedReceipt(
      merchantName: isArabic ? 'زوبا الزمالك' : 'Zooba Zamalek',
      receiptDate: '2026-12-18',
      currency: defaultCurrency,
      items: items,
      subtotalMinorUnits: 82500,
      taxMinorUnits: 11550, // 14% VAT
      serviceChargeMinorUnits: 9900, // 12% service charge
      discountMinorUnits: 0,
      grandTotalMinorUnits: 103950,
      confidenceScore: 0.98,
      isDemoFixture: true,
    );
  }
}
