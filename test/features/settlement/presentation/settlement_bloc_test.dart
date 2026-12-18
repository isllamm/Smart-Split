import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/settlement/domain/entities/group_settlement_summary.dart';
import 'package:smart_split/features/settlement/domain/entities/raw_debt_transfer.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/usecases/record_settlement_use_case.dart';
import 'package:smart_split/features/settlement/domain/usecases/watch_group_settlement_summary_use_case.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_bloc.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_event.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_state.dart';

class _MockWatchSummary extends Mock
    implements WatchGroupSettlementSummaryUseCase;

class _MockRecordSettlement extends Mock implements RecordSettlementUseCase;

void main() {
  late _MockWatchSummary watchSummary;
  late _MockRecordSettlement recordSettlement;
  final now = DateTime.utc(2026, 12, 18);

  final sampleSummary = GroupSettlementSummary(
    group: Group(
      id: 'g1',
      name: 'Dahab',
      currency: CurrencyCode.egp,
      inviteCode: 'SPLIT-1000',
      members: const [],
      createdAt: now,
      updatedAt: now,
    ),
    currency: CurrencyCode.egp,
    memberBalances: const [],
    rawTransfers: const [
      RawDebtTransfer(
        fromMemberId: 'm2',
        toMemberId: 'm1',
        amount: Money(minorUnits: 30000, currency: CurrencyCode.egp),
      ),
      RawDebtTransfer(
        fromMemberId: 'm3',
        toMemberId: 'm1',
        amount: Money(minorUnits: 20000, currency: CurrencyCode.egp),
      ),
    ],
    simplifiedTransfers: const [
      SimplifiedTransfer(
        fromMemberId: 'm2',
        toMemberId: 'm1',
        amount: Money(minorUnits: 50000, currency: CurrencyCode.egp),
      ),
    ],
    recordedSettlements: const [],
  );

  setUpAll(() {
    registerFallbackValue(
      const RecordSettlementParams(
        groupId: 'g1',
        fromMemberId: 'm2',
        toMemberId: 'm1',
        amount: Money(minorUnits: 100, currency: CurrencyCode.egp),
      ),
    );
  });

  setUp(() {
    watchSummary = _MockWatchSummary();
    recordSettlement = _MockRecordSettlement();
  });

  group('SettlementBloc', () {
    blocTest<SettlementBloc, SettlementState>(
      'watches summary and toggles between simplified and raw mode',
      setUp: () {
        when(() => watchSummary('g1'))
            .thenAnswer((_) => Stream.value(sampleSummary));
      },
      build: () => SettlementBloc(
        watchSettlementSummary: watchSummary,
        recordSettlement: recordSettlement,
      ),
      act: (bloc) => bloc
        ..add(const SettlementWatchStarted('g1'))
        ..add(const SettlementViewModeToggled(showSimplified: false)),
      expect: () => [
        const SettlementState(status: SettlementStatus.loading),
        SettlementState(status: SettlementStatus.ready, summary: sampleSummary),
        SettlementState(
          status: SettlementStatus.ready,
          summary: sampleSummary,
          showSimplified: false,
        ),
      ],
      verify: (bloc) {
        expect(bloc.state.reductionPercent, 50);
      },
    );

    blocTest<SettlementBloc, SettlementState>(
      'droppable prevents duplicate rapid SettlementRecorded calls',
      setUp: () {
        when(() => recordSettlement(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return Success(
            Settlement(
              id: 'st1',
              groupId: 'g1',
              fromMemberId: 'm2',
              toMemberId: 'm1',
              amount: const Money(
                minorUnits: 50000,
                currency: CurrencyCode.egp,
              ),
              settledAt: now,
              updatedAt: now,
            ),
          );
        });
      },
      build: () => SettlementBloc(
        watchSettlementSummary: watchSummary,
        recordSettlement: recordSettlement,
      ),
      act: (bloc) {
        const event = SettlementRecorded(
          groupId: 'g1',
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amount: Money(minorUnits: 50000, currency: CurrencyCode.egp),
        );
        bloc
          ..add(event)
          ..add(event);
      },
      wait: const Duration(milliseconds: 120),
      verify: (bloc) {
        expect(bloc.state.status, SettlementStatus.recorded);
        verify(() => recordSettlement(any())).called(1);
      },
    );
  });
}
