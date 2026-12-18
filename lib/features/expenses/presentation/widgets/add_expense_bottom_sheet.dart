import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_event.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Modal bottom sheet for adding a manual expense with Equal, Exact, or
/// Percentage splitting.
class AddExpenseBottomSheet extends StatelessWidget {
  /// Creates an [AddExpenseBottomSheet].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<AddExpenseBloc, AddExpenseState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AddExpenseStatus.submitted) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final bloc = context.read<AddExpenseBloc>();
        return Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg + bottomInset,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addExpense,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const ValueKey('expense_title_field'),
                  decoration: InputDecoration(
                    labelText: l10n.expenseTitleLabel,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) => bloc.add(AddExpenseTitleChanged(value)),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const ValueKey('expense_amount_field'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountLabel(state.currency.code),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (value) =>
                      bloc.add(AddExpenseAmountChanged(value)),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.categoryLabel,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final cat in ExpenseCategory.values)
                      ChoiceChip(
                        label: Text(_categoryLabel(l10n, cat)),
                        selected: state.category == cat,
                        onSelected: (_) =>
                            bloc.add(AddExpenseCategoryChanged(cat)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (state.members.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: state.paidByMemberId.isEmpty
                        ? state.members.first.id
                        : state.paidByMemberId,
                    decoration: InputDecoration(
                      labelText: l10n.paidByFieldLabel,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final member in state.members)
                        DropdownMenuItem(
                          value: member.id,
                          child: Text(member.displayName),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        bloc.add(AddExpensePayerChanged(value));
                      }
                    },
                  ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.splitTypeLabel,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                SegmentedButton<ExpenseSplitType>(
                  segments: [
                    ButtonSegment(
                      value: ExpenseSplitType.equal,
                      label: Text(l10n.splitEqual),
                    ),
                    ButtonSegment(
                      value: ExpenseSplitType.exact,
                      label: Text(l10n.splitExact),
                    ),
                    ButtonSegment(
                      value: ExpenseSplitType.percentage,
                      label: Text(l10n.splitPercentage),
                    ),
                  ],
                  selected: {state.splitType},
                  onSelectionChanged: (selection) {
                    if (selection.isNotEmpty) {
                      bloc.add(AddExpenseSplitTypeChanged(selection.first));
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final member in state.members)
                  _ParticipantSplitRow(
                    memberName: member.displayName,
                    included: state.includedMemberIds.contains(member.id),
                    splitType: state.splitType,
                    currencyCode: state.currency.code,
                    onToggle: () =>
                        bloc.add(AddExpenseParticipantToggled(member.id)),
                    onValueChanged: (val) => bloc.add(
                      AddExpenseMemberInputChanged(
                        memberId: member.id,
                        rawValue: val,
                      ),
                    ),
                  ),
                if (state.status == AddExpenseStatus.failure &&
                    state.failure != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: colors.debtNegative.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.buttonRadius,
                      ),
                    ),
                    child: Text(
                      state.failure!.message,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.debtNegative,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  key: const ValueKey('save_expense_button'),
                  onPressed: state.status == AddExpenseStatus.submitting
                      ? null
                      : () => bloc.add(const AddExpenseSubmitted()),
                  child: Text(l10n.saveExpense),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _categoryLabel(
    AppLocalizations l10n,
    ExpenseCategory category,
  ) {
    return switch (category) {
      ExpenseCategory.food => l10n.catFood,
      ExpenseCategory.accommodation => l10n.catAccommodation,
      ExpenseCategory.transport => l10n.catTransport,
      ExpenseCategory.activities => l10n.catActivities,
      ExpenseCategory.utilities => l10n.catUtilities,
      ExpenseCategory.other => l10n.catOther,
    };
  }
}

class _ParticipantSplitRow extends StatelessWidget {
  const new({
    required this.memberName,
    required this.included,
    required this.splitType,
    required this.currencyCode,
    required this.onToggle,
    required this.onValueChanged,
  });

  final String memberName;
  final bool included;
  final ExpenseSplitType splitType;
  final String currencyCode;
  final VoidCallback onToggle;
  final ValueChanged<String> onValueChanged;

  @override
  Widget build(BuildContext context) {
    final needsInput = splitType != ExpenseSplitType.equal && included;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Checkbox(value: included, onChanged: (_) => onToggle()),
          Expanded(
            child: Text(
              memberName,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (needsInput)
            SizedBox(
              width: 96,
              child: TextField(
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: splitType == ExpenseSplitType.percentage
                      ? '%'
                      : currencyCode,
                  border: const OutlineInputBorder(),
                ),
                onChanged: onValueChanged,
              ),
            ),
        ],
      ),
    );
  }
}
