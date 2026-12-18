import 'dart:math' as math;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_event.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_state.dart';

/// Manages manual expense validation, split strategy input building, and
/// `droppable()` submission.
final class AddExpenseBloc extends Bloc<AddExpenseEvent, AddExpenseState> {
  /// Creates an [AddExpenseBloc].
  new({required this._addManualExpense}) : super(const AddExpenseState()) {
    on<AddExpenseInitialized>(_onInitialized);
    on<AddExpenseTitleChanged>(_onTitleChanged);
    on<AddExpenseAmountChanged>(_onAmountChanged);
    on<AddExpenseCategoryChanged>(_onCategoryChanged);
    on<AddExpensePayerChanged>(_onPayerChanged);
    on<AddExpenseSplitTypeChanged>(_onSplitTypeChanged);
    on<AddExpenseParticipantToggled>(_onParticipantToggled);
    on<AddExpenseMemberInputChanged>(_onMemberInputChanged);
    on<AddExpenseSubmitted>(_onSubmitted, transformer: droppable());
  }

  final AddManualExpenseUseCase _addManualExpense;

  void _onInitialized(
    AddExpenseInitialized event,
    Emitter<AddExpenseState> emit,
  ) {
    final group = event.group;
    final defaultPayer =
        group.currentUserMember?.id ??
        (group.members.isNotEmpty ? group.members.first.id : '');
    emit(
      AddExpenseState(
        groupId: group.id,
        currency: group.currency,
        members: group.members,
        paidByMemberId: defaultPayer,
        includedMemberIds: group.members.map((m) => m.id).toSet(),
      ),
    );
  }

  void _onTitleChanged(
    AddExpenseTitleChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    emit(
      state.copyWith(
        title: event.title,
        status: AddExpenseStatus.editing,
        clearFailure: true,
      ),
    );
  }

  void _onAmountChanged(
    AddExpenseAmountChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    emit(
      state.copyWith(
        amountText: event.amountText,
        status: AddExpenseStatus.editing,
        clearFailure: true,
      ),
    );
  }

  void _onCategoryChanged(
    AddExpenseCategoryChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    emit(state.copyWith(category: event.category, clearFailure: true));
  }

  void _onPayerChanged(
    AddExpensePayerChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    emit(state.copyWith(paidByMemberId: event.memberId, clearFailure: true));
  }

  void _onSplitTypeChanged(
    AddExpenseSplitTypeChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    emit(
      state.copyWith(
        splitType: event.splitType,
        status: AddExpenseStatus.editing,
        clearFailure: true,
      ),
    );
  }

  void _onParticipantToggled(
    AddExpenseParticipantToggled event,
    Emitter<AddExpenseState> emit,
  ) {
    final updated = Set<String>.from(state.includedMemberIds);
    if (updated.contains(event.memberId)) {
      if (updated.length > 1) {
        updated.remove(event.memberId);
      }
    } else {
      updated.add(event.memberId);
    }
    emit(
      state.copyWith(
        includedMemberIds: updated,
        status: AddExpenseStatus.editing,
        clearFailure: true,
      ),
    );
  }

  void _onMemberInputChanged(
    AddExpenseMemberInputChanged event,
    Emitter<AddExpenseState> emit,
  ) {
    final updated = Map<String, String>.from(state.memberCustomInputs);
    updated[event.memberId] = event.rawValue;
    emit(
      state.copyWith(
        memberCustomInputs: updated,
        status: AddExpenseStatus.editing,
        clearFailure: true,
      ),
    );
  }

  Future<void> _onSubmitted(
    AddExpenseSubmitted event,
    Emitter<AddExpenseState> emit,
  ) async {
    final parsedAmount = double.tryParse(state.amountText.trim());
    if (parsedAmount == null || parsedAmount <= 0) {
      emit(
        state.copyWith(
          status: AddExpenseStatus.failure,
          failure: const ValidationFailure(
            'Enter a valid positive expense amount.',
            code: 'invalid_amount_text',
          ),
        ),
      );
      return;
    }

    final totalMoney = Money.fromMajor(parsedAmount, state.currency);
    final activeMembers = state.members
        .where((m) => state.includedMemberIds.contains(m.id))
        .toList(growable: false);

    if (activeMembers.isEmpty) {
      emit(
        state.copyWith(
          status: AddExpenseStatus.failure,
          failure: const ValidationFailure(
            'Select at least one participant.',
            code: 'no_participants',
          ),
        ),
      );
      return;
    }

    final scale = math.pow(10, state.currency.decimalDigits).toInt();
    final participants = <SplitParticipantInput>[];

    for (final member in activeMembers) {
      final raw = state.memberCustomInputs[member.id]?.trim() ?? '';
      switch (state.splitType) {
        case ExpenseSplitType.equal:
        case ExpenseSplitType.itemized:
          participants.add(SplitParticipantInput(memberId: member.id));
        case ExpenseSplitType.exact:
          final val = double.tryParse(raw);
          if (val == null || val < 0) {
            emit(
              state.copyWith(
                status: AddExpenseStatus.failure,
                failure: ValidationFailure(
                  'Enter a valid exact amount for ${member.displayName}.',
                  code: 'invalid_exact_input',
                ),
              ),
            );
            return;
          }
          participants.add(
            SplitParticipantInput(
              memberId: member.id,
              exactMinorUnits: (val * scale).round(),
            ),
          );
        case ExpenseSplitType.percentage:
          final pct = double.tryParse(raw);
          if (pct == null || pct < 0) {
            emit(
              state.copyWith(
                status: AddExpenseStatus.failure,
                failure: ValidationFailure(
                  'Enter a valid percentage for ${member.displayName}.',
                  code: 'invalid_percentage_input',
                ),
              ),
            );
            return;
          }
          participants.add(
            SplitParticipantInput(
              memberId: member.id,
              percentageBasisPoints: (pct * 100).round(),
            ),
          );
      }
    }

    emit(
      state.copyWith(status: AddExpenseStatus.submitting, clearFailure: true),
    );

    final result = await _addManualExpense(
      AddManualExpenseParams(
        groupId: state.groupId,
        title: state.title,
        category: state.category,
        paidByMemberId: state.paidByMemberId,
        totalAmount: totalMoney,
        splitType: state.splitType,
        participants: participants,
      ),
    );

    switch (result) {
      case Success<Expense>():
        emit(state.copyWith(status: AddExpenseStatus.submitted));
      case Err<Expense>(:final failure):
        emit(
          state.copyWith(status: AddExpenseStatus.failure, failure: failure),
        );
    }
  }
}
