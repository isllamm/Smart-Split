import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_cubit.dart';
import 'package:smart_split/features/analytics/presentation/cubit/analytics_state.dart';
import 'package:smart_split/features/analytics/presentation/widgets/category_donut_chart_card.dart';
import 'package:smart_split/features/analytics/presentation/widgets/member_contribution_bars_card.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Prototype Screen 5: Spending Analytics displaying category donut chart,
/// Top Contributor pill, Paid vs Fair Share bars, and daily spend history.
class AnalyticsPage extends StatelessWidget {
  /// Creates an [AnalyticsPage].
  const new({required this.groupId, super.key});

  /// Target group UUID.
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<AnalyticsCubit, AnalyticsState>(
      builder: (context, state) {
        final summary = state.summary;
        if (state.status == AnalyticsStatus.loading && summary == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == AnalyticsStatus.notFound || summary == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.analytics)),
            body: Center(child: Text(l10n.groupNotFound)),
          );
        }

        final top = summary.topContributor;
        return Scaffold(
          appBar: AppBar(
            title: Text('${l10n.analytics} · ${summary.groupName}'),
          ),
          body: summary.expenseCount == 0
              ? Center(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.pie_chart_outline,
                          size: 56,
                          color: colors.primary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          l10n.noAnalyticsTitle,
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.noAnalyticsSubtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                  children: [
                    _AnalyticsHeaderCard(
                      totalSpentLabel: l10n.totalSpentLabel,
                      totalSpentFormatted: summary.totalSpent.format(
                        isArabic: isArabic,
                      ),
                      expensesCountLabel: l10n.expensesCount(
                        summary.expenseCount,
                      ),
                      topContributorLabel: top == null
                          ? null
                          : '${l10n.topContributorLabel}: ${top.displayName}',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    CategoryDonutChartCard(
                      categories: summary.categoryBreakdown,
                      totalSpent: summary.totalSpent,
                      selectedIndex: state.selectedCategoryIndex,
                      isArabic: isArabic,
                      onSelectIndex: (idx) =>
                          context.read<AnalyticsCubit>().selectCategory(idx),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    MemberContributionBarsCard(
                      groupId: summary.groupId,
                      contributions: summary.memberContributions,
                      isArabic: isArabic,
                    ),
                    if (summary.dailySpend.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _DailySpendCard(
                        dailySpend: summary.dailySpend,
                        isArabic: isArabic,
                      ),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _AnalyticsHeaderCard extends StatelessWidget {
  const new({
    required this.totalSpentLabel,
    required this.totalSpentFormatted,
    required this.expensesCountLabel,
    this.topContributorLabel,
  });

  final String totalSpentLabel;
  final String totalSpentFormatted;
  final String expensesCountLabel;
  final String? topContributorLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        gradient: LinearGradient(
          colors: [colors.primary, colors.secondary],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            totalSpentLabel,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            totalSpentFormatted,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  expensesCountLabel,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
              if (topContributorLabel != null)
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    topContributorLabel!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailySpendCard extends StatelessWidget {
  const new({required this.dailySpend, required this.isArabic});

  final List<DailySpendPoint> dailySpend;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final formatter = DateFormat.yMMMd(isArabic ? 'ar' : 'en');
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.dailySpendTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final point in dailySpend)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatter.format(point.dayUtc),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.textPrimary),
                      ),
                    ),
                    Text(
                      point.total.format(isArabic: isArabic),
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: colors.primary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
