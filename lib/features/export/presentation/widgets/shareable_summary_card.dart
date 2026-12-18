import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_cubit.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Branded WhatsApp-ready summary card wrapped in a [RepaintBoundary] so it can
/// be captured cleanly as a crisp 3x PNG image.
class ShareableSummaryCard extends StatelessWidget {
  /// Creates a [ShareableSummaryCard].
  const new({required this.payload, super.key});

  /// Export snapshot containing simplified transfers and totals.
  final SettlementExportPayload payload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isAr = payload.isArabic;

    return Semantics(
      label: '${l10n.shareCardModalTitle} ${payload.groupName}',
      child: Container(
        padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(color: colors.primary.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.appTitle} · ${payload.groupName}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: colors.primary),
                  ),
                ),
                Text(
                  payload.totalSpent.format(isArabic: isAr),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: colors.primary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            const SizedBox(height: AppSpacing.xs),
            if (payload.simplifiedTransfers.isEmpty)
              Text(
                l10n.allSettledTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.owedPositive),
              )
            else
              for (final t in payload.simplifiedTransfers)
                _TransferSummaryRow(
                  fromName:
                      payload.memberNames[t.fromMemberId] ?? t.fromMemberId,
                  toName: payload.memberNames[t.toMemberId] ?? t.toMemberId,
                  paysLabel: l10n.paysLabel,
                  amountText: t.amount.format(isArabic: isAr),
                ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.inviteCodeLabel(payload.inviteCode),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet previewing the WhatsApp/PDF summary card with Export PDF and
/// Share Image actions matching Prototype Screen 4.
class ShareSummaryPreviewSheet extends StatefulWidget {
  /// Creates a [ShareSummaryPreviewSheet].
  const new({required this.payload, super.key});

  /// Settlement export payload rendered and exported by the sheet.
  final SettlementExportPayload payload;

  @override
  State<ShareSummaryPreviewSheet> createState() =>
      _ShareSummaryPreviewSheetState();
}

class _ShareSummaryPreviewSheetState extends State<ShareSummaryPreviewSheet> {
  final GlobalKey _boundaryKey = GlobalKey();

  Future<void> _captureAndShareImage() async {
    final cubit = context.read<ExportSummaryCubit>();
    await SchedulerBinding.instance.endOfFrame;
    final renderObject = _boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      return;
    }
    final image = await renderObject.toImage(pixelRatio: 3);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        return;
      }
      await cubit.exportImageCard(
        pngBytes: byteData.buffer.asUint8List(),
        inviteCode: widget.payload.inviteCode,
        groupName: widget.payload.groupName,
      );
    } finally {
      image.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: BlocConsumer<ExportSummaryCubit, ExportSummaryState>(
        listenWhen: (prev, curr) => prev.status != curr.status,
        listener: (context, state) {
          if (state.status == ExportStatus.ready) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l10n.exportReadyMessage)));
          } else if (state.status == ExportStatus.failure &&
              state.failure != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.failure!.message)));
          }
        },
        builder: (context, state) {
          final isBusy = state.status == ExportStatus.generating;
          return Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.shareCardModalTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.md),
                RepaintBoundary(
                  key: _boundaryKey,
                  child: ShareableSummaryCard(payload: widget.payload),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('export_pdf_button'),
                        onPressed: isBusy
                            ? null
                            : () => context
                                  .read<ExportSummaryCubit>()
                                  .exportPdf(widget.payload),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(l10n.exportPdfButton),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const ValueKey('share_image_button'),
                        onPressed: isBusy ? null : _captureAndShareImage,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(l10n.shareImageButton),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TransferSummaryRow extends StatelessWidget {
  const new({
    required this.fromName,
    required this.toName,
    required this.paysLabel,
    required this.amountText,
  });

  final String fromName;
  final String toName;
  final String paysLabel;
  final String amountText;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$fromName $paysLabel $toName',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            amountText,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: colors.debtNegative),
          ),
        ],
      ),
    );
  }
}
