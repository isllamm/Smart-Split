import 'dart:typed_data';

import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/export/data/datasources/export_file_sharer.dart';
import 'package:smart_split/features/export/data/datasources/settlement_pdf_generator.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/repositories/export_repository.dart';

/// Concrete [ExportRepository] backed by [SettlementPdfGenerator] and
/// [ExportFileSharer].
final class ExportRepositoryImpl implements ExportRepository {
  /// Creates an [ExportRepositoryImpl].
  const new({required this._pdfGenerator, required this._fileSharer});

  final SettlementPdfGenerator _pdfGenerator;
  final ExportFileSharer _fileSharer;

  @override
  Future<Result<Uint8List>> generateSettlementPdf(
    SettlementExportPayload payload,
  ) async {
    try {
      final bytes = await _pdfGenerator.generate(payload);
      return Success(bytes);
    } on Object catch (error) {
      return Err(StorageFailure('Failed to generate PDF: $error'));
    }
  }

  @override
  Future<Result<String>> saveAndShareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? shareText,
  }) async {
    try {
      final path = await _fileSharer.saveAndShare(
        bytes: bytes,
        fileName: fileName,
        mimeType: mimeType,
        shareText: shareText,
      );
      return Success(path);
    } on Object catch (error) {
      return Err(StorageFailure('Failed to share exported file: $error'));
    }
  }
}
