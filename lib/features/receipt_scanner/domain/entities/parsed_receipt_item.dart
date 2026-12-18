import 'package:equatable/equatable.dart';

/// Immutable line item extracted from a receipt photo or demo fixture.
final class ParsedReceiptItem extends Equatable {
  /// Creates a [ParsedReceiptItem].
  const new({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPriceMinorUnits,
    required this.totalPriceMinorUnits,
  });

  /// Client-generated UUID v4 item identifier.
  final String id;

  /// Extracted or edited item name (Arabic or English).
  final String name;

  /// Positive line quantity.
  final int quantity;

  /// Unit price in integer minor units.
  final int unitPriceMinorUnits;

  /// Total line price in integer minor units.
  final int totalPriceMinorUnits;

  /// Returns a copy with overridden fields.
  ParsedReceiptItem copyWith({
    String? id,
    String? name,
    int? quantity,
    int? unitPriceMinorUnits,
    int? totalPriceMinorUnits,
  }) {
    return ParsedReceiptItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unitPriceMinorUnits: unitPriceMinorUnits ?? this.unitPriceMinorUnits,
      totalPriceMinorUnits: totalPriceMinorUnits ?? this.totalPriceMinorUnits,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    quantity,
    unitPriceMinorUnits,
    totalPriceMinorUnits,
  ];
}
