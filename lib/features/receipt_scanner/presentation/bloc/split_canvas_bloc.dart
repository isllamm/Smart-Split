import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/utils/largest_remainder_allocator.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/commit_split_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_state.dart';

/// Event-driven BLoC managing interactive Drag-and-Drop / Tap item assignment,
/// live Largest Remainder tax/service allocation, zero-remainder invariant
/// checks, and atomic Drift persistence.
final class SplitCanvasBloc extends Bloc<SplitCanvasEvent, SplitCanvasState> {
  /// Creates a [SplitCanvasBloc].
  new({required this._itemizedStrategy, required this._commitSplitReceipt})
    : super(const SplitCanvasState()) {
    on<SplitCanvasInitialized>(_onInitialized);
    on<SplitMemberSelected>(_onMemberSelected);
    on<ItemMemberToggled>(_onItemMemberToggled);
    on<ItemAssignedToMember>(_onItemAssignedToMember);
    on<ItemSplitAllToggled>(_onItemSplitAllToggled);
    on<ItemEdited>(_onItemEdited);
    on<TaxToggled>(_onTaxToggled);
    on<ServiceChargeToggled>(_onServiceToggled);
    on<SplitPayerChanged>(_onPayerChanged);
    on<SplitCanvasConfirmed>(_onConfirmed, transformer: droppable());
  }

  final ItemizedReceiptSplitStrategy _itemizedStrategy;
  final CommitSplitReceiptUseCase _commitSplitReceipt;

  void _onInitialized(
    SplitCanvasInitialized event,
    Emitter<SplitCanvasState> emit,
  ) {
    final group = event.group;
    final receipt = event.receipt;
    final members = group.members;
    final defaultMember =
        group.currentUserMember?.id ??
        (members.isNotEmpty ? members.first.id : '');
    final allMemberIds = members.map((m) => m.id).toSet();

    // Assign realistic varied shares for the 4-member sample fixture, matching
    // Prototype Screen 3; otherwise default every item to all group members.
    final assignments = <String, Set<String>>{};
    for (var i = 0; i < receipt.items.length; i++) {
      final item = receipt.items[i];
      if (receipt.isDemoFixture && members.length == 4) {
        assignments[item.id] = switch (i) {
          0 => {members[0].id, members[1].id},
          1 => {members[1].id},
          2 => {members[2].id, members[3].id},
          3 => Set<String>.from(allMemberIds),
          4 => {members[2].id, members[3].id},
          _ => Set<String>.from(allMemberIds),
        };
      } else {
        assignments[item.id] = Set<String>.from(allMemberIds);
      }
    }

    final base = SplitCanvasState(
      groupId: group.id,
      merchantName: receipt.merchantName,
      currency: group.currency,
      members: members,
      items: receipt.items,
      itemAssignments: assignments,
      selectedMemberId: defaultMember,
      paidByMemberId: defaultMember,
      taxMinorUnits: receipt.taxMinorUnits,
      serviceChargeMinorUnits: receipt.serviceChargeMinorUnits,
      discountMinorUnits: receipt.discountMinorUnits,
      confidenceScore: receipt.confidenceScore,
      warnings: receipt.warnings,
      isDemoFixture: receipt.isDemoFixture,
      hasSubtotalMismatch: receipt.hasSubtotalMismatch,
      receiptImagePath: event.receiptImagePath,
    );

    emit(_recomputeTotals(base));
  }

  void _onMemberSelected(
    SplitMemberSelected event,
    Emitter<SplitCanvasState> emit,
  ) {
    emit(state.copyWith(selectedMemberId: event.memberId));
  }

  void _onItemMemberToggled(
    ItemMemberToggled event,
    Emitter<SplitCanvasState> emit,
  ) {
    final nextAssignments = _cloneAssignments(state.itemAssignments);
    final set = nextAssignments.putIfAbsent(event.itemId, () => <String>{});
    if (set.contains(event.memberId)) {
      set.remove(event.memberId);
    } else {
      set.add(event.memberId);
    }
    emit(
      _recomputeTotals(
        state.copyWith(
          itemAssignments: nextAssignments,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onItemAssignedToMember(
    ItemAssignedToMember event,
    Emitter<SplitCanvasState> emit,
  ) {
    final nextAssignments = _cloneAssignments(state.itemAssignments);
    nextAssignments
        .putIfAbsent(event.itemId, () => <String>{})
        .add(event.memberId);
    emit(
      _recomputeTotals(
        state.copyWith(
          itemAssignments: nextAssignments,
          selectedMemberId: event.memberId,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onItemSplitAllToggled(
    ItemSplitAllToggled event,
    Emitter<SplitCanvasState> emit,
  ) {
    final nextAssignments = _cloneAssignments(state.itemAssignments);
    final allIds = state.members.map((m) => m.id).toSet();
    final current = nextAssignments[event.itemId] ?? const <String>{};
    if (current.length == allIds.length && state.selectedMemberId.isNotEmpty) {
      nextAssignments[event.itemId] = {state.selectedMemberId};
    } else {
      nextAssignments[event.itemId] = allIds;
    }
    emit(
      _recomputeTotals(
        state.copyWith(
          itemAssignments: nextAssignments,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onItemEdited(ItemEdited event, Emitter<SplitCanvasState> emit) {
    final trimmedName = event.name.trim();
    if (trimmedName.isEmpty || event.totalMinorUnits < 0) {
      return;
    }
    final nextItems = [
      for (final item in state.items)
        if (item.id == event.itemId)
          item.copyWith(
            name: trimmedName,
            totalPriceMinorUnits: event.totalMinorUnits,
            unitPriceMinorUnits: item.quantity > 0
                ? event.totalMinorUnits ~/ item.quantity
                : event.totalMinorUnits,
          )
        else
          item,
    ];
    emit(
      _recomputeTotals(
        state.copyWith(
          items: nextItems,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onTaxToggled(TaxToggled event, Emitter<SplitCanvasState> emit) {
    emit(
      _recomputeTotals(
        state.copyWith(
          includeTax: !state.includeTax,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onServiceToggled(
    ServiceChargeToggled event,
    Emitter<SplitCanvasState> emit,
  ) {
    emit(
      _recomputeTotals(
        state.copyWith(
          includeService: !state.includeService,
          status: SplitCanvasStatus.editing,
          clearFailure: true,
        ),
      ),
    );
  }

  void _onPayerChanged(
    SplitPayerChanged event,
    Emitter<SplitCanvasState> emit,
  ) {
    emit(state.copyWith(paidByMemberId: event.memberId));
  }

  Future<void> _onConfirmed(
    SplitCanvasConfirmed event,
    Emitter<SplitCanvasState> emit,
  ) async {
    if (state.unassignedCount > 0 || !state.isInvariantVerified) {
      emit(
        state.copyWith(
          status: SplitCanvasStatus.failure,
          failure: const ValidationFailure(
            'Assign every receipt item before saving.',
            code: 'unassigned_receipt_items',
          ),
        ),
      );
      return;
    }

    emit(
      state.copyWith(status: SplitCanvasStatus.submitting, clearFailure: true),
    );

    final result = await _commitSplitReceipt(
      CommitSplitReceiptParams(
        groupId: state.groupId,
        merchantName: state.merchantName,
        paidByMemberId: state.paidByMemberId,
        currency: state.currency,
        memberIds: state.members.map((m) => m.id).toList(growable: false),
        items: _buildLineItemInputs(state.items, state.itemAssignments),
        taxMinorUnits: state.activeTaxMinorUnits,
        serviceChargeMinorUnits: state.activeServiceMinorUnits,
        discountMinorUnits: state.discountMinorUnits,
        receiptImagePath: state.receiptImagePath,
      ),
    );

    switch (result) {
      case Success<Expense>():
        emit(state.copyWith(status: SplitCanvasStatus.submitted));
      case Err<Expense>(:final failure):
        emit(
          state.copyWith(status: SplitCanvasStatus.failure, failure: failure),
        );
    }
  }

  SplitCanvasState _recomputeTotals(SplitCanvasState next) {
    final memberIds = next.members.map((m) => m.id).toList(growable: false);
    final subtotalMinor = next.items.fold<int>(
      0,
      (sum, item) => sum + item.totalPriceMinorUnits,
    );
    final activeTax = next.activeTaxMinorUnits;
    final activeService = next.activeServiceMinorUnits;
    final grandMinor =
        subtotalMinor + activeTax + activeService - next.discountMinorUnits;

    var unassigned = 0;
    for (final item in next.items) {
      final assignees = next.itemAssignments[item.id] ?? const <String>{};
      if (assignees.where(memberIds.contains).isEmpty) {
        unassigned += 1;
      }
    }

    final memberTotals = <String, Money>{
      for (final id in memberIds) id: Money.zero(next.currency),
    };
    var invariantVerified = false;

    if (memberIds.isNotEmpty &&
        next.items.isNotEmpty &&
        unassigned == 0 &&
        grandMinor >= 0) {
      final result = _itemizedStrategy.calculateFromReceipt(
        ItemizedReceiptInput(
          currency: next.currency,
          memberIds: memberIds,
          items: _buildLineItemInputs(next.items, next.itemAssignments),
          taxMinorUnits: activeTax,
          serviceChargeMinorUnits: activeService,
          discountMinorUnits: next.discountMinorUnits,
        ),
      );
      if (result is Success<List<ExpenseSplitAllocation>>) {
        var sumShares = 0;
        for (final alloc in result.value) {
          memberTotals[alloc.memberId] = alloc.amount;
          sumShares += alloc.amount.minorUnits;
        }
        invariantVerified = sumShares == grandMinor;
      }
    } else if (memberIds.isNotEmpty) {
      // Partial live preview for assigned items while user finishes assigning.
      final partial = <String, int>{for (final id in memberIds) id: 0};
      for (final item in next.items) {
        final assignees = (next.itemAssignments[item.id] ?? const <String>{})
            .where(memberIds.contains)
            .toList(growable: false);
        if (assignees.isEmpty) {
          continue;
        }
        final shares = LargestRemainderAllocator.allocate(
          totalMinorUnits: item.totalPriceMinorUnits,
          weights: List<int>.filled(assignees.length, 1),
        );
        for (var i = 0; i < assignees.length; i++) {
          final id = assignees[i];
          partial[id] = (partial[id] ?? 0) + shares[i];
        }
      }
      for (final entry in partial.entries) {
        memberTotals[entry.key] = Money(
          minorUnits: entry.value,
          currency: next.currency,
        );
      }
    }

    return next.copyWith(
      memberTotals: memberTotals,
      subtotal: Money(minorUnits: subtotalMinor, currency: next.currency),
      grandTotal: Money(
        minorUnits: grandMinor < 0 ? 0 : grandMinor,
        currency: next.currency,
      ),
      unassignedCount: unassigned,
      isInvariantVerified: invariantVerified,
    );
  }

  static List<ReceiptLineItemInput> _buildLineItemInputs(
    List<ParsedReceiptItem> items,
    Map<String, Set<String>> assignments,
  ) {
    return [
      for (final item in items)
        ReceiptLineItemInput(
          itemId: item.id,
          name: item.name,
          totalMinorUnits: item.totalPriceMinorUnits,
          assignedMemberIds: (assignments[item.id] ?? const <String>{}).toList(
            growable: false,
          ),
        ),
    ];
  }

  static Map<String, Set<String>> _cloneAssignments(
    Map<String, Set<String>> source,
  ) {
    return {
      for (final entry in source.entries)
        entry.key: Set<String>.from(entry.value),
    };
  }
}
