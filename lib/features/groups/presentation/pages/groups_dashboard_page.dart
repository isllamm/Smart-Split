import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/constants/route_names.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/groups/domain/entities/group_summary.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_state.dart';
import 'package:smart_split/features/groups/presentation/widgets/create_group_sheet.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_bloc.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Prototype Screen 1: Offline-first Groups Dashboard displaying cross-group
/// net balance, local sync outbox status, and active group cards.
class GroupsDashboardPage extends StatelessWidget {
  /// Creates a [GroupsDashboardPage].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<GroupsListBloc, GroupsListState>(
      listenWhen: (prev, curr) =>
          prev.failure != curr.failure && curr.failure != null,
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message)));
        }
      },
      builder: (context, state) {
        final overview = state.overview;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            actions: [
              _OutboxStatusChip(pendingCount: state.pendingSyncCount),
              IconButton(
                key: const ValueKey('open_auth_button'),
                tooltip: l10n.accountTitle,
                onPressed: () => context.push(RouteNames.auth),
                icon: const Icon(Icons.account_circle_outlined),
              ),
              IconButton(
                tooltip: isDark ? l10n.themeLight : l10n.themeDark,
                onPressed: () => context.read<ThemeCubit>().toggleTheme(),
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              ),
              TextButton(
                onPressed: () => context.read<LocaleCubit>().toggleLocale(),
                child: Text(
                  l10n.languageToggle,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('create_group_fab'),
            onPressed: () => _openCreateSheet(context),
            icon: const Icon(Icons.add),
            label: Text(l10n.createGroup),
          ),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                sliver: SliverList.list(
                  children: [
                    _DashboardHeroCard(overview: overview, isArabic: isArabic),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.activeGroups,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
              if (state.status == GroupsListStatus.loading &&
                  overview.summaries.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (overview.summaries.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyGroupsState(
                    onCreateGroup: () => _openCreateSheet(context),
                    onSeedDemo: () => context.read<GroupsListBloc>().add(
                      DemoTripSeedRequested(isArabic: isArabic),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    96,
                  ),
                  sliver: SliverList.separated(
                    itemCount: overview.summaries.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final summary = overview.summaries[index];
                      return _GroupSummaryCard(
                        summary: summary,
                        isArabic: isArabic,
                        onTap: () =>
                            context.push('/groups/${summary.group.id}'),
                        onDelete: () => context.read<GroupsListBloc>().add(
                          GroupSoftDeleted(summary.group.id),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openCreateSheet(BuildContext context) {
    final bloc = context.read<GroupsListBloc>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider<GroupsListBloc>.value(
        value: bloc,
        child: const CreateGroupSheet(),
      ),
    );
  }
}

class _OutboxStatusChip extends StatelessWidget {
  const new({required this.pendingCount});

  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;

    return BlocBuilder<SyncBloc, SyncState>(
      buildWhen: (prev, curr) =>
          prev.status != curr.status || prev.isOnline != curr.isOnline,
      builder: (context, syncState) {
        final hasPending = pendingCount > 0;
        final isOffline = !syncState.isOnline;
        final badgeColor = isOffline
            ? colors.debtNegative
            : (hasPending ? colors.warning : colors.owedPositive);

        final label = isOffline
            ? l10n.syncOfflineLabel
            : (syncState.status == SyncStatus.syncing
                  ? l10n.syncingLabel
                  : (hasPending
                        ? l10n.pendingSyncCount(pendingCount)
                        : l10n.syncedLabel));

        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.read<SyncBloc>().add(const SyncTriggered()),
          child: Container(
            margin: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: badgeColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DashboardHeroCard extends StatelessWidget {
  const new({required this.overview, required this.isArabic});

  final DashboardOverview overview;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final netPrefix = overview.netBalance.isPositive ? '+' : '';

    return Semantics(
      label:
          '${l10n.netBalance} '
          '$netPrefix${overview.netBalance.format(isArabic: isArabic)}',
      child: Container(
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
              l10n.netBalance,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$netPrefix${overview.netBalance.format(isArabic: isArabic)}',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _HeroStatBox(
                    label: l10n.owedToYou,
                    amount: overview.totalOwedToUser,
                    prefix: '+',
                    isArabic: isArabic,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _HeroStatBox(
                    label: l10n.youOwe,
                    amount: overview.totalUserOwes,
                    prefix: '-',
                    isArabic: isArabic,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatBox extends StatelessWidget {
  const new({
    required this.label,
    required this.amount,
    required this.prefix,
    required this.isArabic,
  });

  final String label;
  final Money amount;
  final String prefix;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final displayPrefix = amount.isZero ? '' : prefix;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$displayPrefix${amount.format(isArabic: isArabic)}',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _GroupSummaryCard extends StatelessWidget {
  const new({
    required this.summary,
    required this.isArabic,
    required this.onTap,
    required this.onDelete,
  });

  final GroupSummary summary;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final net = summary.currentUserNetBalance;
    final balanceColor = net.isNegative
        ? colors.debtNegative
        : (net.isPositive ? colors.owedPositive : colors.textSecondary);
    final prefix = net.isPositive ? '+' : '';
    final visibleMembers = summary.group.members.take(4).toList();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: 'group-title-${summary.group.id}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: Text(
                          summary.group.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${l10n.membersCount(summary.group.members.length)}'
                      ' · ${l10n.expensesCount(summary.expenseCount)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        for (final member in visibleMembers)
                          MemberAvatarBadge(member: member, radius: 13),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$prefix${net.format(isArabic: isArabic)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: balanceColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.deleteGroup,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyGroupsState extends StatelessWidget {
  const new({required this.onCreateGroup, required this.onSeedDemo});

  final VoidCallback onCreateGroup;
  final VoidCallback onSeedDemo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.group_add_outlined, size: 56, color: colors.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.emptyGroupsTitle,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.emptyGroupsSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: onCreateGroup,
                icon: const Icon(Icons.add),
                label: Text(l10n.createGroup),
              ),
              OutlinedButton.icon(
                key: const ValueKey('load_demo_trip_button'),
                onPressed: onSeedDemo,
                icon: const Icon(Icons.auto_awesome),
                label: Text(l10n.loadDemoTrip),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
