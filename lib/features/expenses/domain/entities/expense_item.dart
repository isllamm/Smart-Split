import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';

/// Immutable domain entity representing a single line item on an itemized
/// expense or scanned receipt.
final class ExpenseItem extends Equatable {
  /// Creates an [ExpenseItem].
  const new({
    required this.id,
    required this.expenseId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.assignedMemberIds,
    required this.updatedAt,
  });

  /// Unique item UUID v4.
  final String id;

  /// Parent expense UUID.
  final String expenseId;

  /// Item name.
  final String name;

  /// Item quantity.
  final int quantity;

  /// Unit price in minor units.
  final Money unitPrice;

  /// Line total in minor units.
  final Money totalPrice;

  /// Member IDs sharing this item equally.
  final List<String> assignedMemberIds;

  /// UTC last update timestamp.
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    expenseId,
    name,
    quantity,
    unitPrice,
    totalPrice,
    assignedMemberIds,
    updatedAt,
  ];
}
