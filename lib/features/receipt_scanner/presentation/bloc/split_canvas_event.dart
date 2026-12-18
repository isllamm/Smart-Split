import 'package:equatable/equatable.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';

/// Base sealed event hierarchy for `SplitCanvasBloc`.
sealed class SplitCanvasEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Initializes the Split Canvas with a [group] and parsed [receipt].
final class SplitCanvasInitialized extends SplitCanvasEvent {
  /// Creates a [SplitCanvasInitialized] event.
  const new({
    required this.group,
    required this.receipt,
    this.receiptImagePath,
  });

  /// Target expense group.
  final Group group;

  /// Parsed receipt data.
  final ParsedReceipt receipt;

  /// Optional local receipt image path.
  final String? receiptImagePath;

  @override
  List<Object?> get props => [group, receipt, receiptImagePath];
}

/// Changes the currently highlighted member used by tap-to-assign.
final class SplitMemberSelected extends SplitCanvasEvent {
  /// Creates a [SplitMemberSelected] event.
  const new(this.memberId);

  /// Selected member UUID.
  final String memberId;

  @override
  List<Object?> get props => [memberId];
}

/// Toggles assignment of [memberId] on [itemId] (tap-to-assign).
final class ItemMemberToggled extends SplitCanvasEvent {
  /// Creates an [ItemMemberToggled] event.
  const new({required this.itemId, required this.memberId});

  /// Target line item ID.
  final String itemId;

  /// Target member UUID.
  final String memberId;

  @override
  List<Object?> get props => [itemId, memberId];
}

/// Adds [memberId] to [itemId]'s assignees without removing existing members
/// (used by Drag-and-Drop onto a member target pill).
final class ItemAssignedToMember extends SplitCanvasEvent {
  /// Creates an [ItemAssignedToMember] event.
  const new({required this.itemId, required this.memberId});

  /// Dragged line item ID.
  final String itemId;

  /// Drop-target member UUID.
  final String memberId;

  @override
  List<Object?> get props => [itemId, memberId];
}

/// Toggles splitting [itemId] equally across all group members vs only the
/// currently selected member.
final class ItemSplitAllToggled extends SplitCanvasEvent {
  /// Creates an [ItemSplitAllToggled] event.
  const new(this.itemId);

  /// Target line item ID.
  final String itemId;

  @override
  List<Object?> get props => [itemId];
}

/// Updates an extracted line item's name or total price manually.
final class ItemEdited extends SplitCanvasEvent {
  /// Creates an [ItemEdited] event.
  const new({
    required this.itemId,
    required this.name,
    required this.totalMinorUnits,
  });

  /// Target line item ID.
  final String itemId;

  /// Corrected display name.
  final String name;

  /// Corrected total line price in minor units.
  final int totalMinorUnits;

  @override
  List<Object?> get props => [itemId, name, totalMinorUnits];
}

/// Toggles including proportional Tax/VAT in the split total.
final class TaxToggled extends SplitCanvasEvent {
  /// Creates a [TaxToggled] event.
  const new();
}

/// Toggles including proportional Service Charge in the split total.
final class ServiceChargeToggled extends SplitCanvasEvent {
  /// Creates a [ServiceChargeToggled] event.
  const new();
}

/// Updates the member who paid for the receipt.
final class SplitPayerChanged extends SplitCanvasEvent {
  /// Creates a [SplitPayerChanged] event.
  const new(this.memberId);

  /// Payer member UUID.
  final String memberId;

  @override
  List<Object?> get props => [memberId];
}

/// Verifies invariants and commits the itemized expense atomically to Drift.
final class SplitCanvasConfirmed extends SplitCanvasEvent {
  /// Creates a [SplitCanvasConfirmed] event.
  const new();
}
