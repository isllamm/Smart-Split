import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/features/receipt_scanner/domain/usecases/commit_split_receipt_use_case.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_bloc.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_state.dart';

class _MockCommitSplitReceipt extends Mock implements CommitSplitReceiptUseCase;

void main() {
  late _MockCommitSplitReceipt commitSplitReceipt;
  final now = DateTime.utc(2026, 12, 18);

  final sampleGroup = Group(
    id: 'g1',
    name: 'Zooba Night',
    currency: CurrencyCode.egp,
    inviteCode: 'SPLIT-7777',
    createdAt: now,
    updatedAt: now,
    members: [
      GroupMember(
        id: 'm1',
        groupId: 'g1',
        displayName: 'Islam',
        avatarColorHex: '#059669',
        isCurrentUser: true,
        createdAt: now,
        updatedAt: now,
      ),
      GroupMember(
        id: 'm2',
        groupId: 'g1',
        displayName: 'Omar',
        avatarColorHex: '#0D9488',
        isCurrentUser: false,
        createdAt: now,
        updatedAt: now,
      ),
    ],
  );

  const sampleReceipt = ParsedReceipt(
    merchantName: 'Zooba Zamalek',
    currency: CurrencyCode.egp,
    items: [
      ParsedReceiptItem(
        id: 'i1',
        name: 'Taameya',
        quantity: 1,
        unitPriceMinorUnits: 10000,
        totalPriceMinorUnits: 10000,
      ),
    ],
    subtotalMinorUnits: 10000,
    taxMinorUnits: 1400,
    serviceChargeMinorUnits: 1200,
    discountMinorUnits: 0,
    grandTotalMinorUnits: 12600,
    confidenceScore: 0.98,
  );

  setUpAll(() {
    registerFallbackValue(
      const CommitSplitReceiptParams(
        groupId: 'g1',
        merchantName: 'Zooba',
        paidByMemberId: 'm1',
        currency: CurrencyCode.egp,
        memberIds: ['m1'],
        items: [],
        taxMinorUnits: 0,
        serviceChargeMinorUnits: 0,
        discountMinorUnits: 0,
      ),
    );
  });

  setUp(() {
    commitSplitReceipt = _MockCommitSplitReceipt();
  });

  SplitCanvasBloc buildBloc() => SplitCanvasBloc(
    itemizedStrategy: const ItemizedReceiptSplitStrategy(),
    commitSplitReceipt: commitSplitReceipt,
  );

  group('SplitCanvasBloc', () {
    blocTest<SplitCanvasBloc, SplitCanvasState>(
      'recalculates totals on edit, tax/service toggle, and drag-drop',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(
          SplitCanvasInitialized(group: sampleGroup, receipt: sampleReceipt),
        )
        ..add(const TaxToggled())
        ..add(const ServiceChargeToggled())
        ..add(
          const ItemEdited(
            itemId: 'i1',
            name: 'Taameya Deluxe',
            totalMinorUnits: 12000,
          ),
        )
        ..add(const ItemMemberToggled(itemId: 'i1', memberId: 'm2'))
        ..add(const ItemAssignedToMember(itemId: 'i1', memberId: 'm2')),
      verify: (bloc) {
        expect(bloc.state.grandTotal.minorUnits, 12000);
        expect(bloc.state.isInvariantVerified, isTrue);
        expect(bloc.state.memberTotals['m1']?.minorUnits, 6000);
        expect(bloc.state.memberTotals['m2']?.minorUnits, 6000);
      },
    );

    blocTest<SplitCanvasBloc, SplitCanvasState>(
      'blocks confirmation with ValidationFailure when an item is unassigned',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(
          SplitCanvasInitialized(group: sampleGroup, receipt: sampleReceipt),
        )
        ..add(const ItemMemberToggled(itemId: 'i1', memberId: 'm1'))
        ..add(const ItemMemberToggled(itemId: 'i1', memberId: 'm2'))
        ..add(const SplitCanvasConfirmed()),
      verify: (bloc) {
        expect(bloc.state.unassignedCount, 1);
        expect(bloc.state.isInvariantVerified, isFalse);
        expect(bloc.state.status, SplitCanvasStatus.failure);
        expect(bloc.state.failure, isA<ValidationFailure>());
        verifyNever(() => commitSplitReceipt(any()));
      },
    );

    blocTest<SplitCanvasBloc, SplitCanvasState>(
      'commits valid split once with droppable protection',
      setUp: () {
        when(() => commitSplitReceipt(any())).thenAnswer((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return Success(
            Expense(
              id: 'e1',
              groupId: 'g1',
              title: 'Zooba Zamalek',
              category: ExpenseCategory.food,
              paidByMemberId: 'm1',
              totalAmount: const Money(
                minorUnits: 12600,
                currency: CurrencyCode.egp,
              ),
              subtotalAmount: const Money(
                minorUnits: 10000,
                currency: CurrencyCode.egp,
              ),
              taxAmount: const Money(
                minorUnits: 1400,
                currency: CurrencyCode.egp,
              ),
              serviceAmount: const Money(
                minorUnits: 1200,
                currency: CurrencyCode.egp,
              ),
              discountAmount: const Money.zero(CurrencyCode.egp),
              splitType: ExpenseSplitType.itemized,
              splits: const [],
              items: const [],
              incurredAt: now,
              updatedAt: now,
            ),
          );
        });
      },
      build: buildBloc,
      act: (bloc) => bloc
        ..add(
          SplitCanvasInitialized(group: sampleGroup, receipt: sampleReceipt),
        )
        ..add(const SplitCanvasConfirmed())
        ..add(const SplitCanvasConfirmed()),
      wait: const Duration(milliseconds: 120),
      verify: (bloc) {
        expect(bloc.state.status, SplitCanvasStatus.submitted);
        verify(() => commitSplitReceipt(any())).called(1);
      },
    );
  });
}
