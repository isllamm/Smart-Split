import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Bottom summary footer displaying Tax/Service toggles, payer selector,
/// live zero-remainder invariant check badge, and Save Split button.
class SplitInvariantFooter extends StatelessWidget {
  /// Creates a [SplitInvariantFooter].
  const new({
    required this.state,
    required this.isArabic,
    required this.onToggleTax,
    required this.onToggleService,
    required this.onPayerChanged,
    required this.onConfirm,
    super.key,
  });

  /// Current Split Canvas state.
  final SplitCanvasState state;

  /// Whether Arabic formatting is active.
  final bool isArabic;

  /// Toggles proportional Tax/VAT allocation.
  final VoidCallback onToggleTax;

  /// Toggles proportional Service charge allocation.
  final VoidCallback onToggleService;

  /// Changes the paying member ID.
  final ValueChanged<String> onPayerChanged;

  /// Commits the split receipt atomically.
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final taxMoney = Money(
      minorUnits: state.taxMinorUnits,
      currency: state.currency,
    );
    final serviceMoney = Money(
      minorUnits: state.serviceChargeMinorUnits,
      currency: state.currency,
    );
    final invariantColor = state.isInvariantVerified
        ? colors.owedPositive
        : colors.debtNegative;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                FilterChip(
                  label: Text(
                    '${l10n.includeTaxLabel} '
                    '(${taxMoney.format(isArabic: isArabic)})',
                  ),
                  selected: state.includeTax,
                  onSelected: (_) => onToggleTax(),
                ),
                FilterChip(
                  label: Text(
                    '${l10n.includeServiceLabel} '
                    '(${serviceMoney.format(isArabic: isArabic)})',
                  ),
                  selected: state.includeService,
                  onSelected: (_) => onToggleService(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (state.members.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: state.paidByMemberId.isEmpty
                    ? state.members.first.id
                    : state.paidByMemberId,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: l10n.paidByFieldLabel,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final m in state.members)
                    DropdownMenuItem(value: m.id, child: Text(m.displayName)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    onPayerChanged(value);
                  }
                },
              ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.receiptTotalLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  state.grandTotal.format(isArabic: isArabic),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: invariantColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              ),
              child: Text(
                state.isInvariantVerified
                    ? l10n.invariantOkLabel
                    : l10n.invariantWarnLabel,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: invariantColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              key: const ValueKey('confirm_split_button'),
              onPressed: state.status == SplitCanvasStatus.submitting
                  ? null
                  : onConfirm,
              child: Text(l10n.confirmSplitButton),
            ),
          ],
        ),
      ),
    );
  }
}
