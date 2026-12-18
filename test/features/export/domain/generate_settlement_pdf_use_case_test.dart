import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/export/data/datasources/export_file_sharer.dart';
import 'package:smart_split/features/export/data/datasources/settlement_pdf_generator.dart';
import 'package:smart_split/features/export/data/repositories/export_repository_impl.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/usecases/generate_settlement_pdf_use_case.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';

final class _FakeSharer implements ExportFileSharer {
  @override
  Future<String> saveAndShare({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String? shareText,
  }) async => '/tmp/$fileName';
}

void main() {
  Future<ByteData> diskFontLoader(String assetPath) async {
    final bytes = await File(assetPath).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  late GenerateSettlementPdfUseCase useCase;

  setUp(() {
    final generator = SettlementPdfGenerator(fontLoader: diskFontLoader);
    final repo = ExportRepositoryImpl(
      pdfGenerator: generator,
      fileSharer: _FakeSharer(),
    );
    useCase = GenerateSettlementPdfUseCase(repo);
  });

  SettlementExportPayload buildPayload({
    required String groupName,
    required bool isArabic,
  }) {
    return SettlementExportPayload(
      groupName: groupName,
      inviteCode: 'SPLIT-D26',
      currency: CurrencyCode.egp,
      totalSpent: const Money(minorUnits: 504000, currency: CurrencyCode.egp),
      memberBalances: const [
        MemberNetBalance(
          memberId: 'm1',
          netBalance: Money(minorUnits: 113500, currency: CurrencyCode.egp),
        ),
        MemberNetBalance(
          memberId: 'm2',
          netBalance: Money(minorUnits: -113500, currency: CurrencyCode.egp),
        ),
      ],
      simplifiedTransfers: const [
        SimplifiedTransfer(
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amount: Money(minorUnits: 113500, currency: CurrencyCode.egp),
        ),
      ],
      recordedSettlements: const [],
      memberNames: isArabic
          ? const {'m1': 'إسلام', 'm2': 'عمر'}
          : const {'m1': 'Islam', 'm2': 'Omar'},
      isArabic: isArabic,
      generatedAt: DateTime.utc(2026, 12, 18),
    );
  }

  test('generates valid %PDF- bytes for English LTR payload', () async {
    final result = await useCase(
      buildPayload(groupName: 'Dahab Trip 2026', isArabic: false),
    );
    expect(result, isA<Success<Uint8List>>());
    final bytes = (result as Success<Uint8List>).value;
    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });

  test(
    'generates valid %PDF- bytes for Arabic RTL payload with Amiri',
    () async {
      final result = await useCase(
        buildPayload(groupName: 'رحلة دهب ٢٠٢٦', isArabic: true),
      );
      expect(result, isA<Success<Uint8List>>());
      final bytes = (result as Success<Uint8List>).value;
      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
    },
  );

  test('rejects empty group name with ValidationFailure', () async {
    final result = await useCase(
      buildPayload(groupName: '   ', isArabic: false),
    );
    expect(result, isA<Err<Uint8List>>());
    expect((result as Err<Uint8List>).failure, isA<ValidationFailure>());
  });
}
