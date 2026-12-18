import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/usecases/generate_settlement_pdf_use_case.dart';
import 'package:smart_split/features/export/domain/usecases/share_export_file_use_case.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_state.dart';

/// Cubit coordinating single-action PDF and PNG summary card exports.
final class ExportSummaryCubit extends Cubit<ExportSummaryState> {
  /// Creates an [ExportSummaryCubit].
  new({required this._generatePdf, required this._shareFile})
    : super(const ExportSummaryState());

  final GenerateSettlementPdfUseCase _generatePdf;
  final ShareExportFileUseCase _shareFile;

  /// Generates a bilingual settlement PDF and opens the share sheet.
  Future<void> exportPdf(SettlementExportPayload payload) async {
    if (state.status == ExportStatus.generating) {
      return;
    }
    emit(const ExportSummaryState(status: ExportStatus.generating));

    final pdfResult = await _generatePdf(payload);
    switch (pdfResult) {
      case Err<Uint8List>(:final failure):
        emit(
          ExportSummaryState(status: ExportStatus.failure, failure: failure),
        );
        return;
      case Success<Uint8List>(value: final bytes):
        final shareResult = await _shareFile(
          ShareExportFileParams(
            bytes: bytes,
            fileName: 'smart_split_${payload.inviteCode}.pdf',
            mimeType: 'application/pdf',
            shareText: 'Smart Split · ${payload.groupName}',
          ),
        );
        switch (shareResult) {
          case Success<String>(value: final path):
            emit(
              ExportSummaryState(status: ExportStatus.ready, filePath: path),
            );
          case Err<String>(:final failure):
            emit(
              ExportSummaryState(
                status: ExportStatus.failure,
                failure: failure,
              ),
            );
        }
    }
  }

  /// Saves and shares a rendered [pngBytes] WhatsApp-ready summary card.
  Future<void> exportImageCard({
    required Uint8List pngBytes,
    required String inviteCode,
    required String groupName,
  }) async {
    if (state.status == ExportStatus.generating) {
      return;
    }
    emit(const ExportSummaryState(status: ExportStatus.generating));

    final shareResult = await _shareFile(
      ShareExportFileParams(
        bytes: pngBytes,
        fileName: 'smart_split_${inviteCode}_summary.png',
        mimeType: 'image/png',
        shareText: 'Smart Split · $groupName',
      ),
    );
    switch (shareResult) {
      case Success<String>(value: final path):
        emit(ExportSummaryState(status: ExportStatus.ready, filePath: path));
      case Err<String>(:final failure):
        emit(
          ExportSummaryState(status: ExportStatus.failure, failure: failure),
        );
    }
  }
}
