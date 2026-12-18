import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_cubit.dart';
import 'package:smart_split/features/export/presentation/widgets/shareable_summary_card.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/presentation/widgets/member_avatar_badge.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_bloc.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_event.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Prototype Screen 4: Debt Settlement page comparing Raw pairwise debts vs
/// Simplified Minimum Cash Flow transfers, with one-tap Mark Settled actions.
class SettlementPage extends StatelessWidget {
  /// Creates a [SettlementPage].
  const new({required this.groupId, super.key});

  /// Target group UUID.
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<SettlementBloc, SettlementState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status ||
          (prev.failure != curr.failure && curr.failure != null),
      listener: (context, state) {
        if (state.status == SettlementStatus.recorded) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l10n.settlementRecorded)));
        } else if (state.failure != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.failure!.message)));
        }
      },
      builder: (context, state) {
        final summary = state.summary;
        if (state.status == SettlementStatus.loading && summary == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == SettlementStatus.notFound || summary == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.settleUp)),
            body: Center(child: Text(l10n.groupNotFound)),
          );
        }

        final memberMap = {for (final m in summary.group.members) m.id: m};
        final reduction = state.reductionPercent;

        final totalSpentMinor = summary.memberBalances
            .where((b) => b.netBalance.isPositive)
            .fold<int>(0, (sum, b) => sum + b.netBalance.minorUnits);
        final exportPayload = SettlementExportPayload(
          groupName: summary.group.name,
          inviteCode: summary.group.inviteCode,
          currency: summary.currency,
          totalSpent: Money(
            minorUnits: totalSpentMinor,
            currency: summary.currency,
          ),
          memberBalances: summary.memberBalances,
          simplifiedTransfers: summary.simplifiedTransfers,
          recordedSettlements: summary.recordedSettlements,
          memberNames: {
            for (final m in summary.group.members) m.id: m.displayName,
          },
          isArabic: isArabic,
          generatedAt: DateTime.now().toUtc(),
        );

        final transferWidgets = state.showSimplified
            ? [
                for (final t in summary.simplifiedTransfers)
                  _TransferCard(
                    fromMember: memberMap[t.fromMemberId],
                    toMember: memberMap[t.toMemberId],
                    fromFallback: t.fromMemberId,
                    toFallback: t.toMemberId,
                    amount: t.amount,
                    isArabic: isArabic,
                    isSubmitting: state.isSubmitting,
                    onMarkSettled: () {
                      unawaited(HapticFeedback.mediumImpact());
                      context.read<SettlementBloc>().add(
                        SettlementRecorded(
                          groupId: groupId,
                          fromMemberId: t.fromMemberId,
                          toMemberId: t.toMemberId,
                          amount: t.amount,
                        ),
                      );
                    },
                  ),
              ]
            : [
                for (final t in summary.rawTransfers)
                  _TransferCard(
                    fromMember: memberMap[t.fromMemberId],
                    toMember: memberMap[t.toMemberId],
                    fromFallback: t.fromMemberId,
                    toFallback: t.toMemberId,
                    amount: t.amount,
                    isArabic: isArabic,
                    isSubmitting: state.isSubmitting,
                    onMarkSettled: () {
                      unawaited(HapticFeedback.mediumImpact());
                      context.read<SettlementBloc>().add(
                        SettlementRecorded(
                          groupId: groupId,
                          fromMemberId: t.fromMemberId,
                          toMemberId: t.toMemberId,
                          amount: t.amount,
                        ),
                      );
                    },
                  ),
              ];

        return Scaffold(
          appBar: AppBar(
            title: Text('${l10n.settleUp} · ${summary.group.name}'),
            actions: [
              IconButton(
                tooltip: l10n.shareCardModalTitle,
                onPressed: () => _openShareSheet(context, exportPayload),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            children: [
              SegmentedButton<bool>(
                key: const ValueKey('settlement_mode_segmented'),
                segments: [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(
                      l10n.rawDebtsLabel(summary.rawTransfers.length),
                    ),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(
                      l10n.simplifiedDebtsLabel(
                        summary.simplifiedTransfers.length,
                      ),
                    ),
                  ),
                ],
                selected: {state.showSimplified},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    context.read<SettlementBloc>().add(
                      SettlementViewModeToggled(
                        showSimplified: selection.first,
                      ),
                    );
                  }
                },
              ),
              if (reduction > 0) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.owedPositive.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      AppSpacing.buttonRadius,
                    ),
                  ),
                  child: Text(
                    l10n.transfersReducedBadge(reduction),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.owedPositive,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (transferWidgets.isEmpty)
                const _AllSettledCard()
              else
                for (final card in transferWidgets) ...[
                  card,
                  const SizedBox(height: AppSpacing.sm),
                ],
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                key: const ValueKey('open_share_summary_button'),
                onPressed: () => _openShareSheet(context, exportPayload),
                icon: const Icon(Icons.ios_share),
                label: Text(l10n.previewShareCardButton),
              ),
              if (summary.recordedSettlements.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.settledHistoryTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in summary.recordedSettlements) ...[
                  _SettledHistoryTile(
                    settlement: item,
                    memberMap: memberMap,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _openShareSheet(
    BuildContext context,
    SettlementExportPayload payload,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider<ExportSummaryCubit>(
        create: (_) => sl<ExportSummaryCubit>(),
        child: ShareSummaryPreviewSheet(payload: payload),
      ),
    );
  }
}

class _TransferCard extends StatelessWidget {
  const new({
    required this.fromMember,
    required this.toMember,
    required this.fromFallback,
    required this.toFallback,
    required this.amount,
    required this.isArabic,
    required this.isSubmitting,
    required this.onMarkSettled,
  });

  final GroupMember? fromMember;
  final GroupMember? toMember;
  final String fromFallback;
  final String toFallback;
  final Money amount;
  final bool isArabic;
  final bool isSubmitting;
  final VoidCallback onMarkSettled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final fromName = fromMember?.displayName ?? fromFallback;
    final toName = toMember?.displayName ?? toFallback;

    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.md),
        child: Row(
          children: [
            if (fromMember case final sender?) ...[
              MemberAvatarBadge(member: sender, radius: 16),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$fromName ${l10n.paysLabel} $toName',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    amount.format(isArabic: isArabic),
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: colors.debtNegative),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: isSubmitting ? null : onMarkSettled,
              child: Text(l10n.markSettled),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllSettledCard extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 48,
              color: colors.owedPositive,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.allSettledTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.allSettledSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettledHistoryTile extends StatelessWidget {
  const new({
    required this.settlement,
    required this.memberMap,
    required this.isArabic,
  });

  final Settlement settlement;
  final Map<String, GroupMember> memberMap;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final fromName =
        memberMap[settlement.fromMemberId]?.displayName ??
        settlement.fromMemberId;
    final toName =
        memberMap[settlement.toMemberId]?.displayName ?? settlement.toMemberId;

    return Card(
      child: ListTile(
        leading: Icon(Icons.verified_outlined, color: colors.owedPositive),
        title: Text('$fromName ${l10n.paysLabel} $toName'),
        trailing: Text(
          settlement.amount.format(isArabic: isArabic),
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: colors.owedPositive),
        ),
      ),
    );
  }
}
