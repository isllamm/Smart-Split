import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:uuid/uuid.dart';

/// Strict JSON DTO for a single line item from `parse-receipt`.
class ParsedReceiptItemDto {
  /// Creates a [ParsedReceiptItemDto].
  const new({
    required this.name,
    required this.quantity,
    required this.unitPriceMinorUnits,
    required this.totalPriceMinorUnits,
  });

  /// Parses and validates a single item map, throwing [FormatException] on
  /// missing fields, negative prices, or non-positive quantities.
  factory fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final quantity = json['quantity'];
    final unitPrice = json['unitPriceMinorUnits'];
    final totalPrice = json['totalPriceMinorUnits'];

    if (name is! String || name.trim().isEmpty) {
      throw const FormatException(
        'Receipt item name must be a non-empty string.',
      );
    }
    if (quantity is! int || quantity <= 0) {
      throw const FormatException(
        'Receipt item quantity must be positive int.',
      );
    }
    if (unitPrice is! int || unitPrice < 0) {
      throw const FormatException(
        'unitPriceMinorUnits must be non-negative int.',
      );
    }
    if (totalPrice is! int || totalPrice < 0) {
      throw const FormatException(
        'totalPriceMinorUnits must be non-negative int.',
      );
    }

    return ParsedReceiptItemDto(
      name: name.trim(),
      quantity: quantity,
      unitPriceMinorUnits: unitPrice,
      totalPriceMinorUnits: totalPrice,
    );
  }

  /// Item name.
  final String name;

  /// Quantity.
  final int quantity;

  /// Unit price minor units.
  final int unitPriceMinorUnits;

  /// Total line price minor units.
  final int totalPriceMinorUnits;

  /// Converts this DTO to a domain [ParsedReceiptItem] with a fresh UUID.
  ParsedReceiptItem toDomain({required Uuid uuid}) {
    return ParsedReceiptItem(
      id: uuid.v4(),
      name: name,
      quantity: quantity,
      unitPriceMinorUnits: unitPriceMinorUnits,
      totalPriceMinorUnits: totalPriceMinorUnits,
    );
  }
}

/// Strict JSON Data Transfer Object matching the Gemini `parse-receipt` schema.
class ParsedReceiptDto {
  /// Creates a [ParsedReceiptDto].
  const new({
    required this.merchantName,
    required this.currencyCode,
    required this.items,
    required this.subtotalMinorUnits,
    required this.taxMinorUnits,
    required this.serviceChargeMinorUnits,
    required this.discountMinorUnits,
    required this.grandTotalMinorUnits,
    required this.confidenceScore,
    this.receiptDate,
    this.warnings = const [],
  });

  /// Parses and validates a raw JSON response map, throwing [FormatException]
  /// if any required invariant is violated.
  factory fromJson(Map<String, dynamic> json) {
    final merchantName = json['merchantName'];
    final currencyCode = json['currencyCode'];
    final rawItems = json['items'];
    final subtotal = json['subtotalMinorUnits'];
    final tax = json['taxMinorUnits'];
    final service = json['serviceChargeMinorUnits'];
    final discount = json['discountMinorUnits'];
    final grandTotal = json['grandTotalMinorUnits'];
    final confidence = json['confidenceScore'];
    final rawWarnings = json['warnings'];
    final receiptDate = json['receiptDate'];

    if (merchantName is! String || merchantName.trim().isEmpty) {
      throw const FormatException('merchantName must be a non-empty string.');
    }
    if (currencyCode is! String) {
      throw const FormatException('currencyCode must be a string.');
    }
    final normalizedCurrency = currencyCode.trim().toUpperCase();
    final matches = CurrencyCode.values.where(
      (c) => c.code == normalizedCurrency,
    );
    if (matches.isEmpty) {
      throw FormatException('Unsupported currencyCode: $currencyCode.');
    }
    final resolvedCurrency = matches.first;

    if (rawItems is! List || rawItems.isEmpty) {
      throw const FormatException('Receipt must include at least one item.');
    }

    final parsedItems = <ParsedReceiptItemDto>[];
    for (final entry in rawItems) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Each receipt item must be a JSON object.');
      }
      parsedItems.add(ParsedReceiptItemDto.fromJson(entry));
    }

    for (final entry in {
      'subtotalMinorUnits': subtotal,
      'taxMinorUnits': tax,
      'serviceChargeMinorUnits': service,
      'discountMinorUnits': discount,
      'grandTotalMinorUnits': grandTotal,
    }.entries) {
      if (entry.value is! int || (entry.value! as int) < 0) {
        throw FormatException('${entry.key} must be a non-negative integer.');
      }
    }

    if (confidence is! num || confidence < 0 || confidence > 1) {
      throw const FormatException(
        'confidenceScore must be a number between 0.0 and 1.0.',
      );
    }

    final warnings = <String>[];
    if (rawWarnings is List) {
      for (final w in rawWarnings) {
        if (w is String && w.trim().isNotEmpty) {
          warnings.add(w.trim());
        }
      }
    }

    return ParsedReceiptDto(
      merchantName: merchantName.trim(),
      receiptDate: receiptDate is String ? receiptDate : null,
      currencyCode: resolvedCurrency.code,
      items: parsedItems,
      subtotalMinorUnits: subtotal! as int,
      taxMinorUnits: tax! as int,
      serviceChargeMinorUnits: service! as int,
      discountMinorUnits: discount! as int,
      grandTotalMinorUnits: grandTotal! as int,
      confidenceScore: confidence.toDouble(),
      warnings: warnings,
    );
  }

  /// Merchant name.
  final String merchantName;

  /// Optional ISO receipt date string.
  final String? receiptDate;

  /// Supported ISO 4217 currency code.
  final String currencyCode;

  /// Extracted line item DTOs.
  final List<ParsedReceiptItemDto> items;

  /// Reported subtotal in minor units.
  final int subtotalMinorUnits;

  /// Reported tax/VAT in minor units.
  final int taxMinorUnits;

  /// Reported service charge in minor units.
  final int serviceChargeMinorUnits;

  /// Reported discount in minor units.
  final int discountMinorUnits;

  /// Reported grand total in minor units.
  final int grandTotalMinorUnits;

  /// Parser confidence (`0.0..1.0`).
  final double confidenceScore;

  /// Parser warnings.
  final List<String> warnings;

  /// Converts this DTO into a domain [ParsedReceipt].
  ParsedReceipt toDomain({required Uuid uuid, bool isDemoFixture = false}) {
    return ParsedReceipt(
      merchantName: merchantName,
      receiptDate: receiptDate,
      currency: CurrencyCode.fromCode(currencyCode),
      items: [for (final item in items) item.toDomain(uuid: uuid)],
      subtotalMinorUnits: subtotalMinorUnits,
      taxMinorUnits: taxMinorUnits,
      serviceChargeMinorUnits: serviceChargeMinorUnits,
      discountMinorUnits: discountMinorUnits,
      grandTotalMinorUnits: grandTotalMinorUnits,
      confidenceScore: confidenceScore,
      warnings: warnings,
      isDemoFixture: isDemoFixture,
    );
  }
}
