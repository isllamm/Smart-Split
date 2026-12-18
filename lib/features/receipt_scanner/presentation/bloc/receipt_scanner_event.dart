import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';

/// Base sealed event hierarchy for `ReceiptScannerBloc`.
sealed class ReceiptScannerEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Requests capturing a receipt photo via camera and parsing it.
final class ReceiptCameraScanRequested extends ReceiptScannerEvent {
  /// Creates a [ReceiptCameraScanRequested] event.
  const new({required this.defaultCurrency});

  /// Fallback currency code if unclear on the receipt.
  final CurrencyCode defaultCurrency;

  @override
  List<Object?> get props => [defaultCurrency];
}

/// Requests picking a receipt photo from gallery and parsing it.
final class ReceiptGalleryScanRequested extends ReceiptScannerEvent {
  /// Creates a [ReceiptGalleryScanRequested] event.
  const new({required this.defaultCurrency});

  /// Fallback currency code if unclear on the receipt.
  final CurrencyCode defaultCurrency;

  @override
  List<Object?> get props => [defaultCurrency];
}

/// Loads the deterministic bilingual demo receipt offline.
final class ReceiptSampleDemoRequested extends ReceiptScannerEvent {
  /// Creates a [ReceiptSampleDemoRequested] event.
  const new({required this.defaultCurrency, required this.isArabic});

  /// Target currency code.
  final CurrencyCode defaultCurrency;

  /// Whether to load Arabic item names.
  final bool isArabic;

  @override
  List<Object?> get props => [defaultCurrency, isArabic];
}

/// Resets the scanner back to its idle state.
final class ReceiptScannerReset extends ReceiptScannerEvent {
  /// Creates a [ReceiptScannerReset] event.
  const new();
}
