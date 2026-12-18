import 'dart:typed_data';

import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/repositories/export_repository.dart';

/// Validates export input and generates bilingual settlement PDF bytes.
class GenerateSettlementPdfUseCase
    implements UseCase<Uint8List, SettlementExportPayload> {
  /// Creates a [GenerateSettlementPdfUseCase].
  const new(this._repository);

  final ExportRepository _repository;

  @override
  Future<Result<Uint8List>> call(SettlementExportPayload params) {
    if (params.groupName.trim().isEmpty) {
      return Future<Result<Uint8List>>.syncValue(
        const Err(
          ValidationFailure(
            'Group name is required to export a settlement report.',
            code: 'empty_export_group_name',
          ),
        ),
      );
    }
    return _repository.generateSettlementPdf(params);
  }
}
