import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';

/// Submission lifecycle status for `SplitCanvasBloc`.
enum SplitCanvasStatus {
  /// Ready for drag/drop, tap assignment, and editing.
  editing,

  /// Persisting itemized expense to Drift.
  submitting,

  /// Saved cleanly to Drift & `sync_outbox`.
  submitted,

  /// Validation or storage error.
  failure,
}

/// Immutable state for `SplitCanvasBloc`.
final class SplitCanvasState extends Equatable {
  /// Creates a [SplitCanvasState].
  const new({
    this.groupId = '',
    this.merchantName = '',
    this.currency = CurrencyCode.egp,
    this.members = const [],
    this.items = const [],
    this.itemAssignments = const {},
    this.selectedMemberId = '',
    this.paidByMemberId = '',
    this.taxMinorUnits = 0,
    this.serviceChargeMinorUnits = 0,
    this.discountMinorUnits = 0,
    this.includeTax = true,
    this.includeService = true,
    this.confidenceScore = 1.0,
    this.warnings = const [],
    this.isDemoFixture = false,
    this.hasSubtotalMismatch = false,
    this.receiptImagePath,
    this.memberTotals = const {},
    this.subtotal = const Money.zero(CurrencyCode.egp),
    this.grandTotal = const Money.zero(CurrencyCode.egp),
    this.unassignedCount = 0,
    this.isInvariantVerified = false,
    this.status = SplitCanvasStatus.editing,
    this.failure,
  });

  /// Target group UUID.
  final String groupId;

  /// Receipt merchant title.
  final String merchantName;

  /// Ledger currency.
  final CurrencyCode currency;

  /// Participating group members.
  final List<GroupMember> members;

  /// Editable receipt line items.
  final List<ParsedReceiptItem> items;

  /// Item ID -> assigned member IDs.
  final Map<String, Set<String>> itemAssignments;

  /// Active member for tap-to-assign.
  final String selectedMemberId;

  /// Member ID who paid the receipt.
  final String paidByMemberId;

  /// Raw tax/VAT minor units from OCR.
  final int taxMinorUnits;

  /// Raw service charge minor units from OCR.
  final int serviceChargeMinorUnits;

  /// Discount minor units from OCR.
  final int discountMinorUnits;

  /// Whether tax/VAT is included and distributed proportionally.
  final bool includeTax;

  /// Whether service charge is included and distributed proportionally.
  final bool includeService;

  /// OCR confidence score (`0..1`).
  final double confidenceScore;

  /// Parser warnings.
  final List<String> warnings;

  /// Whether loaded from offline demo fixture.
  final bool isDemoFixture;

  /// Whether reported OCR subtotal differed from sum of extracted line items.
  final bool hasSubtotalMismatch;

  /// Optional local path to captured receipt photo.
  final String? receiptImagePath;

  /// Live computed total owed per member ID.
  final Map<String, Money> memberTotals;

  /// Live sum of line item totals.
  final Money subtotal;

  /// Live grand total (`subtotal + activeTax + activeService - discount`).
  final Money grandTotal;

  /// Number of line items with zero assigned members.
  final int unassignedCount;

  /// `true` when all items are assigned and `sum(memberTotals) == grandTotal`.
  final bool isInvariantVerified;

  /// Current canvas status.
  final SplitCanvasStatus status;

  /// Last failure, if any.
  final Failure? failure;

  /// Active tax minor units currently applied.
  int get activeTaxMinorUnits => includeTax ? taxMinorUnits : 0;

  /// Active service minor units currently applied.
  int get activeServiceMinorUnits =>
      includeService ? serviceChargeMinorUnits : 0;

  /// Returns a copy with overridden fields.
  SplitCanvasState copyWith({
    String? groupId,
    String? merchantName,
    CurrencyCode? currency,
    List<GroupMember>? members,
    List<ParsedReceiptItem>? items,
    Map<String, Set<String>>? itemAssignments,
    String? selectedMemberId,
    String? paidByMemberId,
    int? taxMinorUnits,
    int? serviceChargeMinorUnits,
    int? discountMinorUnits,
    bool? includeTax,
    bool? includeService,
    double? confidenceScore,
    List<String>? warnings,
    bool? isDemoFixture,
    bool? hasSubtotalMismatch,
    String? receiptImagePath,
    Map<String, Money>? memberTotals,
    Money? subtotal,
    Money? grandTotal,
    int? unassignedCount,
    bool? isInvariantVerified,
    SplitCanvasStatus? status,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return SplitCanvasState(
      groupId: groupId ?? this.groupId,
      merchantName: merchantName ?? this.merchantName,
      currency: currency ?? this.currency,
      members: members ?? this.members,
      items: items ?? this.items,
      itemAssignments: itemAssignments ?? this.itemAssignments,
      selectedMemberId: selectedMemberId ?? this.selectedMemberId,
      paidByMemberId: paidByMemberId ?? this.paidByMemberId,
      taxMinorUnits: taxMinorUnits ?? this.taxMinorUnits,
      serviceChargeMinorUnits:
          serviceChargeMinorUnits ?? this.serviceChargeMinorUnits,
      discountMinorUnits: discountMinorUnits ?? this.discountMinorUnits,
      includeTax: includeTax ?? this.includeTax,
      includeService: includeService ?? this.includeService,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      warnings: warnings ?? this.warnings,
      isDemoFixture: isDemoFixture ?? this.isDemoFixture,
      hasSubtotalMismatch: hasSubtotalMismatch ?? this.hasSubtotalMismatch,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      memberTotals: memberTotals ?? this.memberTotals,
      subtotal: subtotal ?? this.subtotal,
      grandTotal: grandTotal ?? this.grandTotal,
      unassignedCount: unassignedCount ?? this.unassignedCount,
      isInvariantVerified: isInvariantVerified ?? this.isInvariantVerified,
      status: status ?? this.status,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    groupId,
    merchantName,
    currency,
    members,
    items,
    itemAssignments,
    selectedMemberId,
    paidByMemberId,
    taxMinorUnits,
    serviceChargeMinorUnits,
    discountMinorUnits,
    includeTax,
    includeService,
    confidenceScore,
    warnings,
    isDemoFixture,
    hasSubtotalMismatch,
    receiptImagePath,
    memberTotals,
    subtotal,
    grandTotal,
    unassignedCount,
    isInvariantVerified,
    status,
    failure,
  ];
}
