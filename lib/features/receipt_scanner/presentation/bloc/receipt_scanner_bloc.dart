import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/load_sample_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/parse_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_state.dart';
import 'package:smart_split/features/receipt_scanner/presentation/services/receipt_image_picker_service.dart';

/// Orchestrates camera/gallery picking, Gemini 4 Hydrogen parsing via
/// `ParseReceiptUseCase`, and deterministic sample demo loading with
/// `droppable()` concurrency so duplicate taps never trigger parallel calls.
final class ReceiptScannerBloc
    extends Bloc<ReceiptScannerEvent, ReceiptScannerState> {
  /// Creates a [ReceiptScannerBloc].
  new({
    required this._imagePicker,
    required this._parseReceipt,
    required this._loadSampleReceipt,
  }) : super(const ReceiptScannerState()) {
    on<ReceiptCameraScanRequested>(
      (event, emit) => _scanFromPicker(
        pick: _imagePicker.pickFromCamera,
        defaultCurrency: event.defaultCurrency,
        emit: emit,
      ),
      transformer: droppable(),
    );
    on<ReceiptGalleryScanRequested>(
      (event, emit) => _scanFromPicker(
        pick: _imagePicker.pickFromGallery,
        defaultCurrency: event.defaultCurrency,
        emit: emit,
      ),
      transformer: droppable(),
    );
    on<ReceiptSampleDemoRequested>(
      _onSampleDemoRequested,
      transformer: droppable(),
    );
    on<ReceiptScannerReset>((_, emit) => emit(const ReceiptScannerState()));
  }

  final ReceiptImagePickerService _imagePicker;
  final ParseReceiptUseCase _parseReceipt;
  final LoadSampleReceiptUseCase _loadSampleReceipt;

  Future<void> _scanFromPicker({
    required Future<PickedReceiptImage?> Function() pick,
    required CurrencyCode defaultCurrency,
    required Emitter<ReceiptScannerState> emit,
  }) async {
    emit(const ReceiptScannerState(status: ReceiptScannerStatus.picking));

    PickedReceiptImage? picked;
    try {
      picked = await pick();
    } on Object catch (error) {
      emit(
        ReceiptScannerState(
          status: ReceiptScannerStatus.failure,
          failure: StorageFailure('Failed to access image: $error'),
        ),
      );
      return;
    }

    if (picked == null) {
      emit(const ReceiptScannerState());
      return;
    }

    emit(
      ReceiptScannerState(
        status: ReceiptScannerStatus.scanning,
        imagePath: picked.path,
      ),
    );

    final result = await _parseReceipt(
      ParseReceiptParams(
        imageBytes: picked.bytes,
        mimeType: picked.mimeType,
        defaultCurrency: defaultCurrency,
      ),
    );

    switch (result) {
      case Success<ParsedReceipt>(:final value):
        emit(
          ReceiptScannerState(
            status: ReceiptScannerStatus.parsed,
            parsedReceipt: value,
            imagePath: picked.path,
          ),
        );
      case Err<ParsedReceipt>(:final failure):
        emit(
          ReceiptScannerState(
            status: ReceiptScannerStatus.failure,
            imagePath: picked.path,
            failure: failure,
          ),
        );
    }
  }

  Future<void> _onSampleDemoRequested(
    ReceiptSampleDemoRequested event,
    Emitter<ReceiptScannerState> emit,
  ) async {
    emit(const ReceiptScannerState(status: ReceiptScannerStatus.scanning));

    final result = await _loadSampleReceipt(
      LoadSampleReceiptParams(
        defaultCurrency: event.defaultCurrency,
        isArabic: event.isArabic,
      ),
    );

    switch (result) {
      case Success<ParsedReceipt>(:final value):
        emit(
          ReceiptScannerState(
            status: ReceiptScannerStatus.parsed,
            parsedReceipt: value,
          ),
        );
      case Err<ParsedReceipt>(:final failure):
        emit(
          ReceiptScannerState(
            status: ReceiptScannerStatus.failure,
            failure: failure,
          ),
        );
    }
  }
}
