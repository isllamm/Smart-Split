import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Draggable receipt line item supporting both Drag-and-Drop onto member pills,
/// tap-to-toggle for the selected member, Split All, and inline editing.
class DraggableReceiptItemCard extends StatelessWidget {
  /// Creates a [DraggableReceiptItemCard].
  const new({
    required this.item,
    required this.currency,
    required this.members,
    required this.assignedMemberIds,
    required this.selectedMemberId,
    required this.isArabic,
    required this.onTapAssignSelected,
    required this.onSplitAll,
    required this.onEdit,
    super.key,
  });

  /// Line item entity.
  final ParsedReceiptItem item;

  /// Receipt currency.
  final CurrencyCode currency;

  /// All group members.
  final List<GroupMember> members;

  /// Member IDs currently assigned to [item].
  final Set<String> assignedMemberIds;

  /// Currently selected member ID.
  final String selectedMemberId;

  /// Whether Arabic formatting is active.
  final bool isArabic;

  /// Toggles assignment for `selectedMemberId`.
  final VoidCallback onTapAssignSelected;

  /// Toggles splitting equally across all members.
  final VoidCallback onSplitAll;

  /// Opens the edit dialog for this item.
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final assignedMembers = members
        .where((m) => assignedMemberIds.contains(m.id))
        .toList();
    final isAssignedToSelected = assignedMemberIds.contains(selectedMemberId);
    final isUnassigned = assignedMembers.isEmpty;
    final itemMoney = Money(
      minorUnits: item.totalPriceMinorUnits,
      currency: currency,
    );

    final borderColor = isUnassigned
        ? colors.debtNegative
        : (isAssignedToSelected ? colors.primary : colors.border);

    final cardContent = Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: BorderSide(
          color: borderColor,
          width: isAssignedToSelected || isUnassigned ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: onTapAssignSelected,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.drag_indicator,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      item.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    itemMoney.format(isArabic: isArabic),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  IconButton(
                    tooltip: l10n.editItemTitle,
                    visualDensity: VisualDensity.compact,
                    onPressed: onEdit,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: isUnassigned
                        ? Text(
                            l10n.unassignedLabel,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.debtNegative,
                                  fontWeight: FontWeight.w700,
                                ),
                          )
                        : Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final m in assignedMembers)
                                MemberAvatarBadge(member: m, radius: 11),
                            ],
                          ),
                  ),
                  TextButton(onPressed: onSplitAll, child: Text(l10n.splitAll)),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return LongPressDraggable<String>(
      data: item.id,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          child: Text(
            '${item.name} · ${itemMoney.format(isArabic: isArabic)}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.45, child: cardContent),
      child: cardContent,
    );
  }
}
