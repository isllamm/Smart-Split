import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/load_sample_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/parse_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_state.dart';
import 'package:smart_split/features/receipt_scanner/presentation/services/receipt_image_picker_service.dart';

class _MockPicker extends Mock implements ReceiptImagePickerService;

class _MockParseReceipt extends Mock implements ParseReceiptUseCase;

class _MockLoadSample extends Mock implements LoadSampleReceiptUseCase;

void main() {
  late _MockPicker picker;
  late _MockParseReceipt parseReceipt;
  late _MockLoadSample loadSample;

  const sampleReceipt = ParsedReceipt(
    merchantName: 'Zooba Zamalek',
    currency: CurrencyCode.egp,
    items: [
      ParsedReceiptItem(
        id: 'i1',
        name: 'Taameya',
        quantity: 1,
        unitPriceMinorUnits: 9000,
        totalPriceMinorUnits: 9000,
      ),
    ],
    subtotalMinorUnits: 9000,
    taxMinorUnits: 1260,
    serviceChargeMinorUnits: 1080,
    discountMinorUnits: 0,
    grandTotalMinorUnits: 11340,
    confidenceScore: 0.98,
    isDemoFixture: true,
  );

  setUpAll(() {
    registerFallbackValue(
      ParseReceiptParams(
        imageBytes: Uint8List.fromList([1, 2, 3]),
        mimeType: 'image/jpeg',
        defaultCurrency: CurrencyCode.egp,
      ),
    );
    registerFallbackValue(
      const LoadSampleReceiptParams(
        defaultCurrency: CurrencyCode.egp,
        isArabic: false,
      ),
    );
  });

  setUp(() {
    picker = _MockPicker();
    parseReceipt = _MockParseReceipt();
    loadSample = _MockLoadSample();
  });

  group('ReceiptScannerBloc', () {
    blocTest<ReceiptScannerBloc, ReceiptScannerState>(
      'loads bilingual sample demo receipt',
      setUp: () {
        when(() => loadSample(any()))
            .thenAnswer((_) async => const Success(sampleReceipt));
      },
      build: () => ReceiptScannerBloc(
        imagePicker: picker,
        parseReceipt: parseReceipt,
        loadSampleReceipt: loadSample,
      ),
      act: (bloc) => bloc.add(
        const ReceiptSampleDemoRequested(
          defaultCurrency: CurrencyCode.egp,
          isArabic: false,
        ),
      ),
      expect: () => [
        const ReceiptScannerState(status: ReceiptScannerStatus.scanning),
        const ReceiptScannerState(
          status: ReceiptScannerStatus.parsed,
          parsedReceipt: sampleReceipt,
        ),
      ],
    );

    blocTest<ReceiptScannerBloc, ReceiptScannerState>(
      'droppable ignores duplicate rapid camera scan taps',
      setUp: () {
        when(() => picker.pickFromCamera()).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return (
            bytes: Uint8List.fromList([10, 20, 30]),
            mimeType: 'image/jpeg',
            path: '/tmp/receipt.jpg',
          );
        });
        when(() => parseReceipt(any()))
            .thenAnswer((_) async => const Success(sampleReceipt));
      },
      build: () => ReceiptScannerBloc(
        imagePicker: picker,
        parseReceipt: parseReceipt,
        loadSampleReceipt: loadSample,
      ),
      act: (bloc) {
        bloc
          ..add(
            const ReceiptCameraScanRequested(defaultCurrency: CurrencyCode.egp),
          )
          ..add(
            const ReceiptCameraScanRequested(defaultCurrency: CurrencyCode.egp),
          );
      },
      wait: const Duration(milliseconds: 120),
      verify: (bloc) {
        expect(bloc.state.status, ReceiptScannerStatus.parsed);
        verify(() => picker.pickFromCamera()).called(1);
        verify(() => parseReceipt(any())).called(1);
      },
    );

    blocTest<ReceiptScannerBloc, ReceiptScannerState>(
      'emits failure when receipt parse fails',
      setUp: () {
        when(() => picker.pickFromGallery()).thenAnswer(
          (_) async => (
            bytes: Uint8List.fromList([1, 2]),
            mimeType: 'image/png',
            path: '/tmp/bad.png',
          ),
        );
        when(() => parseReceipt(any())).thenAnswer(
          (_) async => const Err(ReceiptParseFailure('Unreadable receipt')),
        );
      },
      build: () => ReceiptScannerBloc(
        imagePicker: picker,
        parseReceipt: parseReceipt,
        loadSampleReceipt: loadSample,
      ),
      act: (bloc) => bloc.add(
        const ReceiptGalleryScanRequested(defaultCurrency: CurrencyCode.egp),
      ),
      verify: (bloc) {
        expect(bloc.state.status, ReceiptScannerStatus.failure);
        expect(bloc.state.failure, isA<ReceiptParseFailure>());
      },
    );
  });
}
