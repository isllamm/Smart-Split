import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Interactive donut chart card wrapped in [RepaintBoundary] and [Semantics]
/// showing category spending breakdown in exact integer percentages.
class CategoryDonutChartCard extends StatelessWidget {
  /// Creates a [CategoryDonutChartCard].
  const new({
    required this.categories,
    required this.totalSpent,
    required this.selectedIndex,
    required this.isArabic,
    required this.onSelectIndex,
    super.key,
  });

  /// Sorted category spending buckets.
  final List<CategorySpendSummary> categories;

  /// Overall group spending total.
  final Money totalSpent;

  /// Currently highlighted slice index.
  final int? selectedIndex;

  /// Whether Arabic formatting is active.
  final bool isArabic;

  /// Callback when a user taps a slice or legend item.
  final ValueChanged<int?> onSelectIndex;

  static const List<Color> _palette = [
    Color(0xFF059669),
    Color(0xFF0D9488),
    Color(0xFF6366F1),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF0284C7),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.byCategoryTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Semantics(
                  label:
                      '${l10n.byCategoryTitle} '
                      '${totalSpent.format(isArabic: isArabic)}',
                  child: RepaintBoundary(
                    child: SizedBox(
                      width: 148,
                      height: 148,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 46,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (!event.isInterestedForInteractions) {
                                    return;
                                  }
                                  final idx = response
                                      ?.touchedSection
                                      ?.touchedSectionIndex;
                                  if (idx != null && idx >= 0) {
                                    onSelectIndex(idx);
                                  }
                                },
                              ),
                              sections: [
                                for (var i = 0; i < categories.length; i++)
                                  PieChartSectionData(
                                    color: _palette[i % _palette.length],
                                    value: categories[i].shareBasisPoints
                                        .toDouble(),
                                    radius: selectedIndex == i ? 28 : 22,
                                    showTitle: false,
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 78,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                totalSpent.format(isArabic: isArabic),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    children: [
                      for (var i = 0; i < categories.length; i++)
                        _CategoryLegendRow(
                          label: _categoryLabel(l10n, categories[i].category),
                          color: _palette[i % _palette.length],
                          amount: categories[i].total.format(
                            isArabic: isArabic,
                          ),
                          percentLabel:
                              '${categories[i].sharePercent.toStringAsFixed(0)}'
                              '%',
                          isSelected: selectedIndex == i,
                          onTap: () => onSelectIndex(i),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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

class _CategoryLegendRow extends StatelessWidget {
  const new({
    required this.label,
    required this.color,
    required this.amount,
    required this.percentLabel,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final String amount;
  final String percentLabel;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  percentLabel,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
                Text(amount, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
