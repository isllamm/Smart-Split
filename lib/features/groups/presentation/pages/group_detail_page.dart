import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_bloc.dart';
import 'package:smart_split/features/expenses/presentation/bloc/add_expense_event.dart';
import 'package:smart_split/features/expenses/presentation/widgets/add_expense_bottom_sheet.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_bloc.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_state.dart';
import 'package:smart_split/features/groups/presentation/cubit/group_filter_cubit.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Prototype Screen 2: Group Detail page showing invite code, member stack,
/// Expenses / Balances segmented toggle, and quick CTAs for Add Expense,
/// AI Receipt Scanner, and Debt Settlement.
class GroupDetailPage extends StatelessWidget {
  /// Creates a [GroupDetailPage].
  const new({required this.groupId, super.key});

  /// Target group UUID.
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<GroupDetailBloc, GroupDetailState>(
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
        final group = state.group;
        if (state.status == GroupDetailStatus.loading && group == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == GroupDetailStatus.notFound || group == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.appTitle)),
            body: Center(child: Text(l10n.groupNotFound)),
          );
        }

        final balances = state.settlementSummary?.memberBalances ?? const [];

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('add_expense_fab'),
            onPressed: () => _openAddExpenseSheet(context, group),
            icon: const Icon(Icons.add),
            label: Text(l10n.addExpense),
          ),
          body: BlocBuilder<GroupFilterCubit, GroupFilterState>(
            builder: (context, filterState) {
              return CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: 112,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Hero(
                        tag: 'group-title-${group.id}',
                        child: Material(
                          type: MaterialType.transparency,
                          child: Text(
                            group.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      IconButton(
                        key: const ValueKey('open_analytics_button'),
                        tooltip: l10n.analytics,
                        onPressed: () =>
                            context.push('/groups/${group.id}/analytics'),
                        icon: const Icon(Icons.pie_chart_outline),
                      ),
                      IconButton(
                        tooltip: l10n.addMember,
                        onPressed: () =>
                            _openAddMemberDialog(context, group.id),
                        icon: const Icon(Icons.person_add_outlined),
                      ),
                    ],
                  ),
                  SliverPadding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      96,
                    ),
                    sliver: SliverList.list(
                      children: [
                        _GroupHeaderCard(group: group),
                        const SizedBox(height: AppSpacing.md),
                        _QuickActionRow(group: group),
                        const SizedBox(height: AppSpacing.md),
                        SegmentedButton<GroupDetailTab>(
                          segments: [
                            ButtonSegment(
                              value: GroupDetailTab.expenses,
                              label: Text(l10n.expensesTab),
                            ),
                            ButtonSegment(
                              value: GroupDetailTab.balances,
                              label: Text(l10n.balancesTab),
                            ),
                          ],
                          selected: {filterState.activeTab},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              context.read<GroupFilterCubit>().selectTab(
                                selection.first,
                              );
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (filterState.activeTab == GroupDetailTab.expenses)
                          _ExpensesTabList(
                            expenses: state.expenses,
                            members: group.members,
                            isArabic: isArabic,
                            onDeleteExpense: (id) => context
                                .read<GroupDetailBloc>()
                                .add(GroupExpenseSoftDeleted(id)),
                          )
                        else
                          _BalancesTabList(
                            balances: balances,
                            members: group.members,
                            isArabic: isArabic,
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _openAddExpenseSheet(BuildContext context, Group group) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider<AddExpenseBloc>(
        create: (_) => sl<AddExpenseBloc>()..add(AddExpenseInitialized(group)),
        child: const AddExpenseBottomSheet(),
      ),
    );
  }

  Future<void> _openAddMemberDialog(BuildContext context, String groupId) {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<GroupDetailBloc>();

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.addMember),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: l10n.memberNameLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              bloc.add(
                GroupMemberAdded(
                  groupId: groupId,
                  displayName: controller.text,
                ),
              );
              Navigator.of(dialogContext).pop();
            },
            child: Text(l10n.create),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }
}

class _GroupHeaderCard extends StatelessWidget {
  const new({required this.group});

  final Group group;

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.membersCount(group.members.length),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l10n.inviteCodeLabel(group.inviteCode),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final member in group.members)
                  Chip(
                    avatar: MemberAvatarBadge(member: member, radius: 12),
                    label: Text(member.displayName),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  const new({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                context.push('/groups/${group.id}/scan', extra: group),
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(l10n.scanReceipt),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: FilledButton.icon(
            key: const ValueKey('go_to_settle_button'),
            onPressed: () => context.push('/groups/${group.id}/settle'),
            icon: const Icon(Icons.swap_horiz),
            label: Text(l10n.settleUp),
          ),
        ),
      ],
    );
  }
}

class _ExpensesTabList extends StatelessWidget {
  const new({
    required this.expenses,
    required this.members,
    required this.isArabic,
    required this.onDeleteExpense,
  });

  final List<Expense> expenses;
  final List<GroupMember> members;
  final bool isArabic;
  final ValueChanged<String> onDeleteExpense;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final memberNames = {for (final m in members) m.id: m.displayName};

    if (expenses.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
          child: Text(
            l10n.noExpensesYet,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final expense in expenses) ...[
          Card(
            child: ListTile(
              title: Text(
                expense.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Text(
                l10n.paidByLabel(memberNames[expense.paidByMemberId] ?? '?'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    expense.totalAmount.format(isArabic: isArabic),
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: colors.primary),
                  ),
                  IconButton(
                    tooltip: l10n.deleteExpense,
                    onPressed: () => onDeleteExpense(expense.id),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _BalancesTabList extends StatelessWidget {
  const new({
    required this.balances,
    required this.members,
    required this.isArabic,
  });

  final List<MemberNetBalance> balances;
  final List<GroupMember> members;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final memberMap = {for (final m in members) m.id: m};
    var maxAbs = 1;
    for (final b in balances) {
      final absVal = b.netBalance.minorUnits.abs();
      if (absVal > maxAbs) {
        maxAbs = absVal;
      }
    }

    return Column(
      children: [
        for (final item in balances) ...[
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (memberMap[item.memberId] case final member?) ...[
                        MemberAvatarBadge(member: member, radius: 13),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: Text(
                          memberMap[item.memberId]?.displayName ??
                              item.memberId,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        '${item.netBalance.isPositive ? '+' : ''}'
                        '${item.netBalance.format(isArabic: isArabic)}',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: item.netBalance.isNegative
                              ? colors.debtNegative
                              : colors.owedPositive,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LinearProgressIndicator(
                    value: item.netBalance.minorUnits.abs() / maxAbs,
                    color: item.netBalance.isNegative
                        ? colors.debtNegative
                        : colors.owedPositive,
                    backgroundColor: colors.surfaceVariant,
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
