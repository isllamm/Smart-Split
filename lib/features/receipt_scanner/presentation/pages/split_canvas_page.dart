import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_state.dart';
import 'package:smart_split/features/receipt_scanner/presentation/widgets/draggable_receipt_item_card.dart';
import 'package:smart_split/features/receipt_scanner/presentation/widgets/member_drop_target_pill.dart';
import 'package:smart_split/features/receipt_scanner/presentation/widgets/split_invariant_footer.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Prototype Screen 3: Interactive Drag-and-Drop & Tap-to-Assign Split Canvas
/// with live Largest Remainder Tax/Service allocation and invariant badge.
class SplitCanvasPage extends StatelessWidget {
  /// Creates a [SplitCanvasPage].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<SplitCanvasBloc, SplitCanvasState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == SplitCanvasStatus.submitted) {
          unawaited(HapticFeedback.mediumImpact());
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.splitSavedMessage)));
          if (context.canPop()) {
            context.pop();
          }
        } else if (state.status == SplitCanvasStatus.failure &&
            state.failure != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final bloc = context.read<SplitCanvasBloc>();
        final confidencePct = (state.confidenceScore * 100).round();

        return Scaffold(
          appBar: AppBar(title: Text(state.merchantName)),
          body: ListView(
            key: const ValueKey('split_canvas_list'),
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            children: [
              // AI Confidence Header
              Container(
                padding: const EdgeInsetsDirectional.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.aiConfidenceBadge(confidencePct),
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: colors.primary),
                    ),
                    if (state.isDemoFixture)
                      Text(
                        l10n.demoFixtureBadge,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              if (state.hasSubtotalMismatch) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(
                      AppSpacing.buttonRadius,
                    ),
                  ),
                  child: Text(
                    l10n.subtotalMismatchWarning,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.tapOrDragHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              // Member Drop Target Pills
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.members.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final member = state.members[index];
                    return SizedBox(
                      width: 108,
                      child: MemberDropTargetPill(
                        member: member,
                        total:
                            state.memberTotals[member.id] ??
                            Money.zero(state.currency),
                        isSelected: state.selectedMemberId == member.id,
                        isArabic: isArabic,
                        onTap: () => bloc.add(SplitMemberSelected(member.id)),
                        onItemDropped: (itemId) => bloc.add(
                          ItemAssignedToMember(
                            itemId: itemId,
                            memberId: member.id,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in state.items) ...[
                DraggableReceiptItemCard(
                  item: item,
                  currency: state.currency,
                  members: state.members,
                  assignedMemberIds:
                      state.itemAssignments[item.id] ?? const <String>{},
                  selectedMemberId: state.selectedMemberId,
                  isArabic: isArabic,
                  onTapAssignSelected: () => bloc.add(
                    ItemMemberToggled(
                      itemId: item.id,
                      memberId: state.selectedMemberId,
                    ),
                  ),
                  onSplitAll: () => bloc.add(ItemSplitAllToggled(item.id)),
                  onEdit: () => _openEditItemDialog(context, state, item),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.sm),
              SplitInvariantFooter(
                state: state,
                isArabic: isArabic,
                onToggleTax: () => bloc.add(const TaxToggled()),
                onToggleService: () => bloc.add(const ServiceChargeToggled()),
                onPayerChanged: (id) => bloc.add(SplitPayerChanged(id)),
                onConfirm: () => bloc.add(const SplitCanvasConfirmed()),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openEditItemDialog(
    BuildContext context,
    SplitCanvasState state,
    ParsedReceiptItem item,
  ) {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<SplitCanvasBloc>();
    final scale = math.pow(10, state.currency.decimalDigits).toInt();
    final nameController = TextEditingController(text: item.name);
    final priceController = TextEditingController(
      text: (item.totalPriceMinorUnits / scale).toStringAsFixed(2),
    );

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.editItemTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: l10n.itemNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.itemPriceLabel(state.currency.code),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final parsedPrice = double.tryParse(priceController.text.trim());
              if (parsedPrice != null && parsedPrice >= 0) {
                bloc.add(
                  ItemEdited(
                    itemId: item.id,
                    name: nameController.text,
                    totalMinorUnits: (parsedPrice * scale).round(),
                  ),
                );
              }
              Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.saveChanges),
          ),
        ],
      ),
    ).whenComplete(() {
      nameController.dispose();
      priceController.dispose();
    });
  }
}
