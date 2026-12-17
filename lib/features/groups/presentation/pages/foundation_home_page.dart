import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Phase 1 foundation landing screen demonstrating the Material 3 Emerald/Teal
/// design system, live Light/Dark & EN/AR RTL switching, and pure Dart
/// `DebtSimplifier` financial invariants.
class FoundationHomePage extends StatelessWidget {
  /// Creates a [FoundationHomePage].
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final transfersResult = sl<DebtSimplifier>().simplify(const [
      MemberNetBalance(
        memberId: 'Islam',
        netBalance: Money(minorUnits: 113500, currency: CurrencyCode.egp),
      ),
      MemberNetBalance(
        memberId: 'Omar',
        netBalance: Money(minorUnits: -48500, currency: CurrencyCode.egp),
      ),
      MemberNetBalance(
        memberId: 'Sara',
        netBalance: Money(minorUnits: -42500, currency: CurrencyCode.egp),
      ),
      MemberNetBalance(
        memberId: 'Nour',
        netBalance: Money(minorUnits: -22500, currency: CurrencyCode.egp),
      ),
    ]);

    final transfers = switch (transfersResult) {
      Success<List<SimplifiedTransfer>>(:final value) => value,
      Err<List<SimplifiedTransfer>>() => const <SimplifiedTransfer>[],
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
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
      body: ListView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        children: [
          const _NetBalanceShowcaseCard(),
          const SizedBox(height: AppSpacing.lg),
          _PhaseStatusCard(
            title: l10n.phase1StatusTitle,
            subtitle: l10n.phase1StatusSubtitle,
            invariantLabel: l10n.invariantVerified,
          ),
          const SizedBox(height: AppSpacing.lg),
          _LiveSimplificationCard(
            title: l10n.sampleSimplificationTitle,
            subtitle: l10n.sampleSimplificationSubtitle,
            paysLabel: l10n.paysLabel,
            transfers: transfers,
            isArabic: isArabic,
          ),
        ],
      ),
    );
  }
}

class _NetBalanceShowcaseCard extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    const netAmount = Money(minorUnits: 160000, currency: CurrencyCode.egp);
    const owedAmount = Money(minorUnits: 191000, currency: CurrencyCode.egp);
    const debtAmount = Money(minorUnits: 31000, currency: CurrencyCode.egp);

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
            l10n.netBalance,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '+${netAmount.format(isArabic: isArabic)}',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _BalancePill(
                  label: l10n.owedToYou,
                  value: '+${owedAmount.format(isArabic: isArabic)}',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _BalancePill(
                  label: l10n.youOwe,
                  value: '-${debtAmount.format(isArabic: isArabic)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalancePill extends StatelessWidget {
  const new({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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
            value,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _PhaseStatusCard extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.invariantLabel,
  });

  final String title;
  final String subtitle;
  final String invariantLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.owedPositive.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
              ),
              child: Text(
                invariantLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.owedPositive,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveSimplificationCard extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.paysLabel,
    required this.transfers,
    required this.isArabic,
  });

  final String title;
  final String subtitle;
  final String paysLabel;
  final List<SimplifiedTransfer> transfers;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
            for (final transfer in transfers) ...[
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${transfer.fromMemberId} $paysLabel '
                        '${transfer.toMemberId}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      transfer.amount.format(isArabic: isArabic),
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: colors.owedPositive),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
