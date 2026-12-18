import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/usecases/generate_settlement_pdf_use_case.dart';
import 'package:smart_split/features/export/domain/usecases/share_export_file_use_case.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_cubit.dart';
import 'package:smart_split/features/export/presentation/cubit/export_summary_state.dart';

class _MockGeneratePdf extends Mock implements GenerateSettlementPdfUseCase;

class _MockShareFile extends Mock implements ShareExportFileUseCase;

void main() {
  late _MockGeneratePdf generatePdf;
  late _MockShareFile shareFile;

  final payload = SettlementExportPayload(
    groupName: 'Dahab Trip',
    inviteCode: 'SPLIT-D1',
    currency: CurrencyCode.egp,
    totalSpent: const Money(minorUnits: 50000, currency: CurrencyCode.egp),
    memberBalances: const [],
    simplifiedTransfers: const [],
    recordedSettlements: const [],
    memberNames: const {},
    isArabic: false,
    generatedAt: DateTime.utc(2026, 12, 18),
  );

  setUpAll(() {
    registerFallbackValue(payload);
    registerFallbackValue(
      ShareExportFileParams(
        bytes: Uint8List(0),
        fileName: 'a.pdf',
        mimeType: 'application/pdf',
      ),
    );
  });

  setUp(() {
    generatePdf = _MockGeneratePdf();
    shareFile = _MockShareFile();
  });

  ExportSummaryCubit buildCubit() =>
      ExportSummaryCubit(generatePdf: generatePdf, shareFile: shareFile);

  blocTest<ExportSummaryCubit, ExportSummaryState>(
    'emits generating -> ready on successful PDF export',
    build: () {
      when(() => generatePdf(any()))
          .thenAnswer((_) async => Success(Uint8List.fromList([1, 2, 3])));
      when(() => shareFile(any()))
          .thenAnswer((_) async => const Success('/tmp/smart_split.pdf'));
      return buildCubit();
    },
    act: (cubit) => cubit.exportPdf(payload),
    expect: () => [
      const ExportSummaryState(status: ExportStatus.generating),
      const ExportSummaryState(
        status: ExportStatus.ready,
        filePath: '/tmp/smart_split.pdf',
      ),
    ],
  );

  blocTest<ExportSummaryCubit, ExportSummaryState>(
    'emits failure when PDF generator returns ValidationFailure',
    build: () {
      when(() => generatePdf(any())).thenAnswer(
        (_) async => const Err(ValidationFailure('Missing group name')),
      );
      return buildCubit();
    },
    act: (cubit) => cubit.exportPdf(payload),
    expect: () => [
      const ExportSummaryState(status: ExportStatus.generating),
      const ExportSummaryState(
        status: ExportStatus.failure,
        failure: ValidationFailure('Missing group name'),
      ),
    ],
  );

  blocTest<ExportSummaryCubit, ExportSummaryState>(
    'emits generating -> ready on PNG card export',
    build: () {
      when(() => shareFile(any()))
          .thenAnswer((_) async => const Success('/tmp/card.png'));
      return buildCubit();
    },
    act: (cubit) => cubit.exportImageCard(
      pngBytes: Uint8List.fromList([137, 80, 78, 71]),
      inviteCode: 'SPLIT-D1',
      groupName: 'Dahab Trip',
    ),
    expect: () => [
      const ExportSummaryState(status: ExportStatus.generating),
      const ExportSummaryState(
        status: ExportStatus.ready,
        filePath: '/tmp/card.png',
      ),
    ],
  );
}
