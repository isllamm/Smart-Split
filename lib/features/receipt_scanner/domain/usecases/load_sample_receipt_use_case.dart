import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart';

/// Input parameters for [LoadSampleReceiptUseCase].
final class LoadSampleReceiptParams extends Equatable {
  /// Creates [LoadSampleReceiptParams].
  const new({required this.defaultCurrency, required this.isArabic});

  /// Target currency for the demo receipt.
  final CurrencyCode defaultCurrency;

  /// Whether to load Arabic or English item labels.
  final bool isArabic;

  @override
  List<Object?> get props => [defaultCurrency, isArabic];
}

/// Loads a deterministic bilingual sample receipt for offline demonstration.
class LoadSampleReceiptUseCase
    implements UseCase<ParsedReceipt, LoadSampleReceiptParams> {
  /// Creates a [LoadSampleReceiptUseCase].
  const new(this._repository);

  final ReceiptScannerRepository _repository;

  @override
  Future<Result<ParsedReceipt>> call(LoadSampleReceiptParams params) =>
      _repository.loadSampleReceipt(
        defaultCurrency: params.defaultCurrency,
        isArabic: params.isArabic,
      );
}
