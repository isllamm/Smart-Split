import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_state.dart';
import 'package:smart_split/l10n/generated/app_localizations.dart';

/// Route extra payload passed from `ReceiptScannerPage` to `SplitCanvasPage`.
final class SplitCanvasRouteArgs {
  /// Creates [SplitCanvasRouteArgs].
  const new({required this.receipt, this.imagePath, this.group});

  /// Parsed receipt returned by Gemini 4 Hydrogen or demo fixture.
  final ParsedReceipt receipt;

  /// Optional local path to the captured receipt image.
  final String? imagePath;

  /// Optional preloaded group to avoid an extra lookup during in-app routing.
  final Group? group;
}

/// Entry screen for capturing/picking a receipt photo or launching the offline
/// bilingual Zooba sample receipt.
class ReceiptScannerPage extends StatelessWidget {
  /// Creates a [ReceiptScannerPage].
  const new({
    required this.groupId,
    this.defaultCurrency = CurrencyCode.egp,
    this.group,
    super.key,
  });

  /// Target group UUID.
  final String groupId;

  /// Default currency fallback for OCR parsing.
  final CurrencyCode defaultCurrency;

  /// Optional preloaded group forwarded to `SplitCanvasPage`.
  final Group? group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<ReceiptScannerBloc, ReceiptScannerState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == ReceiptScannerStatus.parsed &&
            state.parsedReceipt != null) {
          context.pushReplacement(
            '/groups/$groupId/split',
            extra: SplitCanvasRouteArgs(
              receipt: state.parsedReceipt!,
              imagePath: state.imagePath,
              group: group,
            ),
          );
        }
      },
      builder: (context, state) {
        final bloc = context.read<ReceiptScannerBloc>();
        final isBusy =
            state.status == ReceiptScannerStatus.picking ||
            state.status == ReceiptScannerStatus.scanning;

        return Scaffold(
          appBar: AppBar(title: Text(l10n.receiptScannerTitle)),
          body: ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(AppSpacing.xl),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.document_scanner_outlined,
                          size: 36,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.receiptScannerTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.scannerSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (isBusy)
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          l10n.scanningReceiptMessage,
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                FilledButton.icon(
                  onPressed: () => bloc.add(
                    ReceiptCameraScanRequested(
                      defaultCurrency: defaultCurrency,
                    ),
                  ),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.captureReceiptCamera),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => bloc.add(
                    ReceiptGalleryScanRequested(
                      defaultCurrency: defaultCurrency,
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.pickReceiptGallery),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.tonalIcon(
                  key: const ValueKey('try_sample_receipt_button'),
                  onPressed: () => bloc.add(
                    ReceiptSampleDemoRequested(
                      defaultCurrency: defaultCurrency,
                      isArabic: isArabic,
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(l10n.trySampleReceipt),
                ),
              ],
              if (state.status == ReceiptScannerStatus.failure &&
                  state.failure != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(AppSpacing.md),
                    child: Text(
                      state.failure!.message,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colors.debtNegative,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
