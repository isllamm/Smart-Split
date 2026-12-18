import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Card comparing each member's amount paid vs fair share owed, wrapped in
/// [RepaintBoundary] for smooth scrolling.
class MemberContributionBarsCard extends StatelessWidget {
  /// Creates a [MemberContributionBarsCard].
  const new({
    required this.groupId,
    required this.contributions,
    required this.isArabic,
    super.key,
  });

  /// Owning group UUID (used to construct avatar helper entity).
  final String groupId;

  /// Member contributions sorted descending by total paid.
  final List<MemberContributionSummary> contributions;

  /// Whether Arabic formatting is active.
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;

    var maxValue = 1;
    for (final item in contributions) {
      if (item.totalPaid.minorUnits > maxValue) {
        maxValue = item.totalPaid.minorUnits;
      }
      if (item.totalFairShare.minorUnits > maxValue) {
        maxValue = item.totalFairShare.minorUnits;
      }
    }

    final now = DateTime.utc(2026);
    return RepaintBoundary(
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.memberContributionsTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final item in contributions) ...[
                Semantics(
                  label:
                      '${item.displayName} ${l10n.paidAmountLabel} '
                      '${item.totalPaid.format(isArabic: isArabic)}',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          MemberAvatarBadge(
                            member: GroupMember(
                              id: item.memberId,
                              groupId: groupId,
                              displayName: item.displayName,
                              avatarColorHex: item.avatarColorHex,
                              isCurrentUser: false,
                              createdAt: now,
                              updatedAt: now,
                            ),
                            radius: 12,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              item.displayName,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            item.totalPaid.format(isArabic: isArabic),
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: colors.primary),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      LinearProgressIndicator(
                        value: item.totalPaid.minorUnits / maxValue,
                        minHeight: 7,
                        color: colors.primary,
                        backgroundColor: colors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: item.totalFairShare.minorUnits / maxValue,
                              minHeight: 5,
                              color: colors.secondary.withValues(alpha: 0.65),
                              backgroundColor: colors.surfaceVariant,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${l10n.fairShareLabel}: '
                            '${item.totalFairShare.format(isArabic: isArabic)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
