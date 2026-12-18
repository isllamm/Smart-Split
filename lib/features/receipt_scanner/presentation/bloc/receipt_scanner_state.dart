import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';

/// Lifecycle status for `ReceiptScannerBloc`.
enum ReceiptScannerStatus {
  /// Ready for user action.
  idle,

  /// Device camera or gallery picker is open.
  picking,

  /// Sending image to Gemini 4 Hydrogen Edge Function.
  scanning,

  /// Receipt parsed cleanly and ready to open Split Canvas.
  parsed,

  /// Error occurred during pick or parse.
  failure,
}

/// Immutable state for `ReceiptScannerBloc`.
final class ReceiptScannerState extends Equatable {
  /// Creates a [ReceiptScannerState].
  const new({
    this.status = ReceiptScannerStatus.idle,
    this.parsedReceipt,
    this.imagePath,
    this.failure,
  });

  /// Current scanner status.
  final ReceiptScannerStatus status;

  /// Parsed receipt result when [status] is [ReceiptScannerStatus.parsed].
  final ParsedReceipt? parsedReceipt;

  /// Local image file path if captured/picked from device.
  final String? imagePath;

  /// Last failure when [status] is [ReceiptScannerStatus.failure].
  final Failure? failure;

  @override
  List<Object?> get props => [status, parsedReceipt, imagePath, failure];
}
