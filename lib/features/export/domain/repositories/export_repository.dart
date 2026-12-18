import 'dart:typed_data';

import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';

/// Domain contract for generating bilingual PDF reports and sharing files.
abstract interface class ExportRepository {
  /// Generates raw PDF bytes for [payload].
  Future<Result<Uint8List>> generateSettlementPdf(
    SettlementExportPayload payload,
  );

  /// Persists [bytes] to a temporary file named [fileName] and invokes the
  /// platform share sheet. Returns the saved file path on success.
  Future<Result<String>> saveAndShareFile({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? shareText,
  });
}
