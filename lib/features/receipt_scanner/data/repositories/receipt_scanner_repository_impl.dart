import 'dart:async';
import 'dart:typed_data';

import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_image_compressor.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_scanner_demo_fixture_datasource.dart';
import 'package:smart_split/features/receipt_scanner/data/datasources/receipt_scanner_remote_datasource.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/repositories/receipt_scanner_repository.dart';
import 'package:uuid/uuid.dart';

/// Concrete implementation of [ReceiptScannerRepository] combining client image
/// compression, Supabase Gemini Edge Function parsing, and offline demo fixture
/// fallback.
class ReceiptScannerRepositoryImpl implements ReceiptScannerRepository {
  /// Creates a [ReceiptScannerRepositoryImpl].
  const new({
    required this._compressor,
    required this._remoteDataSource,
    required this._demoFixtureDataSource,
    required this._uuid,
  });

  final ReceiptImageCompressor _compressor;
  final ReceiptScannerRemoteDataSource _remoteDataSource;
  final ReceiptScannerDemoFixtureDataSource _demoFixtureDataSource;
  final Uuid _uuid;

  @override
  Future<Result<ParsedReceipt>> parseReceiptImage({
    required Uint8List imageBytes,
    required String mimeType,
    required CurrencyCode defaultCurrency,
  }) async {
    try {
      final compressed = await _compressor.compress(imageBytes);
      final dto = await _remoteDataSource.parseReceipt(
        imageBytes: compressed,
        mimeType: mimeType,
        defaultCurrency: defaultCurrency,
      );
      return Success(dto.toDomain(uuid: _uuid));
    } on FormatException catch (error) {
      return Err(ReceiptParseFailure('Invalid receipt data: ${error.message}'));
    } on TimeoutException {
      return const Err(
        NetworkFailure(
          'Receipt parsing timed out. Please try again or use sample mode.',
          code: 'receipt_scan_timeout',
        ),
      );
    } on Object catch (error) {
      return Err(NetworkFailure('Unable to scan receipt: $error'));
    }
  }

  @override
  Future<Result<ParsedReceipt>> loadSampleReceipt({
    required CurrencyCode defaultCurrency,
    required bool isArabic,
  }) {
    final sample = _demoFixtureDataSource.loadSample(
      defaultCurrency: defaultCurrency,
      isArabic: isArabic,
    );
    return Future.syncValue(Success(sample));
  }
}
