import 'dart:typed_data';

import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';

/// Domain repository contract for parsing receipt images via remote Gemini AI
/// Edge Function or loading offline bilingual demo fixtures.
abstract interface class ReceiptScannerRepository {
  /// Sends compressed [imageBytes] to the remote receipt parser Edge Function.
  Future<Result<ParsedReceipt>> parseReceiptImage({
    required Uint8List imageBytes,
    required String mimeType,
    required CurrencyCode defaultCurrency,
  });

  /// Loads a deterministic bilingual sample receipt for offline demonstration.
  Future<Result<ParsedReceipt>> loadSampleReceipt({
    required CurrencyCode defaultCurrency,
    required bool isArabic,
  });
}
