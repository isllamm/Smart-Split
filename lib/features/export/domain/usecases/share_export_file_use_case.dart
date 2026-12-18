import 'dart:typed_data';

import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/export/domain/repositories/export_repository.dart';

/// Input parameters for [ShareExportFileUseCase].
final class ShareExportFileParams {
  /// Creates [ShareExportFileParams].
  const new({
    required this.bytes,
    required this.fileName,
    required this.mimeType,
    this.shareText,
  });

  /// Binary file payload (PDF or PNG).
  final Uint8List bytes;

  /// Target file name written into temporary storage.
  final String fileName;

  /// MIME type passed to the share sheet.
  final String mimeType;

  /// Optional accompanying caption/message.
  final String? shareText;
}

/// Saves and shares an exported PDF or image summary card.
class ShareExportFileUseCase implements UseCase<String, ShareExportFileParams> {
  /// Creates a [ShareExportFileUseCase].
  const new(this._repository);

  final ExportRepository _repository;

  @override
  Future<Result<String>> call(ShareExportFileParams params) {
    return _repository.saveAndShareFile(
      bytes: params.bytes,
      fileName: params.fileName,
      mimeType: params.mimeType,
      shareText: params.shareText,
    );
  }
}
