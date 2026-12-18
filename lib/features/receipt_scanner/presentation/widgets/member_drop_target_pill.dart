import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';

/// Interactive member selector and `DragTarget<String>` drop zone showing the
/// member's live running share total.
class MemberDropTargetPill extends StatelessWidget {
  /// Creates a [MemberDropTargetPill].
  const new({
    required this.member,
    required this.total,
    required this.isSelected,
    required this.isArabic,
    required this.onTap,
    required this.onItemDropped,
    super.key,
  });

  /// Member represented by this pill.
  final GroupMember member;

  /// Live computed share total owed by [member].
  final Money total;

  /// Whether [member] is currently highlighted for tap-to-assign.
  final bool isSelected;

  /// Whether Arabic formatting should be used.
  final bool isArabic;

  /// Called when the user taps the pill to select [member].
  final VoidCallback onTap;

  /// Called when a draggable receipt item ID is dropped onto this member.
  final ValueChanged<String> onItemDropped;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return DragTarget<String>(
      onAcceptWithDetails: (details) {
        unawaited(HapticFeedback.selectionClick());
        onItemDropped(details.data);
      },
      builder: (context, candidateData, _) {
        final isHovered = candidateData.isNotEmpty;
        final borderColor = isHovered || isSelected
            ? colors.primary
            : colors.border;
        final bgColor = isHovered || isSelected
            ? colors.primary.withValues(alpha: 0.12)
            : colors.surface;

        return Semantics(
          button: true,
          selected: isSelected,
          label: '${member.displayName} ${total.format(isArabic: isArabic)}',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                border: Border.all(
                  color: borderColor,
                  width: isHovered || isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MemberAvatarBadge(member: member, radius: 14),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    member.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    total.format(isArabic: isArabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
