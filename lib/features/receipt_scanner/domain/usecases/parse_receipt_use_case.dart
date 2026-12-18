import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart';

/// Input parameters for [ParseReceiptUseCase].
final class ParseReceiptParams extends Equatable {
  /// Creates [ParseReceiptParams].
  const new({
    required this.imageBytes,
    required this.mimeType,
    required this.defaultCurrency,
  });

  /// Raw image bytes captured from camera or gallery.
  final Uint8List imageBytes;

  /// Image MIME type (`image/jpeg`, `image/png`, or `image/webp`).
  final String mimeType;

  /// Fallback currency code when the receipt does not clearly show one.
  final CurrencyCode defaultCurrency;

  @override
  List<Object?> get props => [imageBytes, mimeType, defaultCurrency];
}

/// Validates receipt image constraints and delegates multimodal parsing to
/// [ReceiptScannerRepository].
class ParseReceiptUseCase
    implements UseCase<ParsedReceipt, ParseReceiptParams> {
  /// Creates a [ParseReceiptUseCase].
  const new(this._repository);

  /// Maximum allowed raw image size (`5 MB`).
  static const int maxBytes = 5 * 1024 * 1024;

  /// Allowed receipt image MIME types.
  static const Set<String> allowedMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  final ReceiptScannerRepository _repository;

  @override
  Future<Result<ParsedReceipt>> call(ParseReceiptParams params) {
    if (params.imageBytes.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Receipt image cannot be empty.',
            code: 'empty_receipt_image',
          ),
        ),
      );
    }
    if (params.imageBytes.lengthInBytes > maxBytes) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Receipt image exceeds the 5 MB upload limit.',
            code: 'receipt_image_too_large',
          ),
        ),
      );
    }
    if (!allowedMimeTypes.contains(params.mimeType)) {
      return Future.syncValue(
        Err(
          ValidationFailure(
            'Unsupported image format: ${params.mimeType}.',
            code: 'unsupported_image_mime',
          ),
        ),
      );
    }

    return _repository.parseReceiptImage(
      imageBytes: params.imageBytes,
      mimeType: params.mimeType,
      defaultCurrency: params.defaultCurrency,
    );
  }
}
