import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/analytics/domain/entities/group_analytics_summary.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_event.dart';
import 'package:smart_split/features/expenses/domain/entities/add_expense_draft.dart';
import 'package:smart_split/features/expenses/domain/entities/expense.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_item.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/repositories/expense_repository.dart';
import 'package:smart_split/features/expenses/domain/strategies/split_strategy.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/export/domain/entities/settlement_export_payload.dart';
import 'package:smart_split/features/export/domain/repositories/export_repository.dart';
import 'package:smart_split/features/export/domain/usecases/share_export_file_use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:smart_split/features/groups/domain/usecases/add_group_member_use_case.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';
import 'package:smart_split/features/groups/presentation/bloc/group_detail_event.dart';
import 'package:smart_split/features/groups/presentation/bloc/groups_list_event.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt.dart';
import 'package:smart_split/features/receipt_scanner/domain/entities/parsed_receipt_item.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/receipt_scanner_event.dart';
import 'package:smart_split/features/receipt_scanner/presentation/bloc/split_canvas_event.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/settlement.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/repositories/settlement_repository.dart';
import 'package:smart_split/features/settlement/domain/usecases/record_settlement_use_case.dart';
import 'package:smart_split/features/settlement/presentation/bloc/settlement_event.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:smart_split/features/sync/domain/entities/sync_report.dart';
import 'package:smart_split/features/sync/presentation/bloc/sync_event.dart';

class _MockExpenseRepository extends Mock implements ExpenseRepository;

class _MockGroupRepository extends Mock implements GroupRepository;

class _MockSettlementRepository extends Mock implements SettlementRepository;

class _MockExportRepository extends Mock implements ExportRepository;

void main() {
  final now = DateTime.utc(2026, 12, 18);
  const egp100 = Money(minorUnits: 10000, currency: CurrencyCode.egp);
  const egp0 = Money.zero(CurrencyCode.egp);

  test('Result<T> helpers cover Success and Err branches', () {
    const ok = Success<int>(42);
    const err = Err<int>(ValidationFailure('bad', code: 'x'));
    expect(ok.isSuccess, isTrue);
    expect(ok.isFailure, isFalse);
    expect(ok.valueOrNull, 42);
    expect(ok.failureOrNull, isNull);
    expect(ok.fold<int>((_) => -1, (v) => v * 2), 84);
    expect(ok.props, [42]);

    expect(err.isSuccess, isFalse);
    expect(err.isFailure, isTrue);
    expect(err.valueOrNull, isNull);
    expect(err.failureOrNull, const ValidationFailure('bad', code: 'x'));
    expect(err.fold<String>((f) => f.message, (v) => '$v'), 'bad');
    expect(err.props, [const ValidationFailure('bad', code: 'x')]);
  });

  test('Domain entities expose stable value equality props', () {
    final member = GroupMember(
      id: 'm1',
      groupId: 'g1',
      displayName: 'Islam Samir',
      avatarColorHex: '#059669',
      isCurrentUser: true,
      createdAt: now,
      updatedAt: now,
    );
    expect(member.initials, 'IS');
    expect(
      GroupMember(
        id: 'm2',
        groupId: 'g1',
        displayName: 'Omar',
        avatarColorHex: '#0D9488',
        isCurrentUser: false,
        createdAt: now,
        updatedAt: now,
      ).initials,
      'OM',
    );
    expect(member.props, hasLength(9));

    final group = Group(
      id: 'g1',
      name: 'Dahab',
      currency: CurrencyCode.egp,
      inviteCode: 'SPLIT-D1',
      members: [member],
      createdAt: now,
      updatedAt: now,
    );
    expect(group.currentUserMember, member);
    expect(group.props, hasLength(9));

    const alloc = ExpenseSplitAllocation(memberId: 'm1', amount: egp100);
    const input = SplitParticipantInput(
      memberId: 'm1',
      exactMinorUnits: 5000,
      percentageBasisPoints: 5000,
    );
    const line = ReceiptLineItemInput(
      itemId: 'i1',
      name: 'Tea',
      totalMinorUnits: 2000,
      assignedMemberIds: ['m1'],
    );
    expect(alloc.props, ['m1', egp100]);
    expect(input.props, ['m1', 5000, 5000]);
    expect(line.props, [
      'i1',
      'Tea',
      2000,
      const ['m1'],
    ]);

    const draft = AddExpenseDraft(
      groupId: 'g1',
      title: 'Tea',
      category: ExpenseCategory.food,
      paidByMemberId: 'm1',
      totalAmount: egp100,
      subtotalAmount: egp100,
      taxAmount: egp0,
      serviceAmount: egp0,
      discountAmount: egp0,
      splitType: ExpenseSplitType.equal,
      splits: [alloc],
    );
    expect(draft.props, hasLength(15));

    final item = ExpenseItem(
      id: 'ei1',
      expenseId: 'e1',
      name: 'Coffee',
      quantity: 2,
      unitPrice: egp100,
      totalPrice: egp100,
      assignedMemberIds: const ['m1'],
      updatedAt: now,
    );
    expect(item.props, hasLength(8));

    final exportPayload = SettlementExportPayload(
      groupName: 'Dahab',
      inviteCode: 'SPLIT-D1',
      currency: CurrencyCode.egp,
      totalSpent: egp100,
      memberBalances: const [
        MemberNetBalance(memberId: 'm1', netBalance: egp100),
      ],
      simplifiedTransfers: const [
        SimplifiedTransfer(
          fromMemberId: 'm2',
          toMemberId: 'm1',
          amount: egp100,
        ),
      ],
      recordedSettlements: const [],
      memberNames: const {'m1': 'Islam'},
      isArabic: false,
      generatedAt: now,
    );
    expect(exportPayload.props, hasLength(10));

    const cat = CategorySpendSummary(
      category: ExpenseCategory.food,
      total: egp100,
      expenseCount: 1,
      shareBasisPoints: 10000,
    );
    const contrib = MemberContributionSummary(
      memberId: 'm1',
      displayName: 'Islam',
      avatarColorHex: '#059669',
      totalPaid: egp100,
      totalFairShare: egp100,
      netBalance: egp0,
    );
    final daily = DailySpendPoint(dayUtc: now, total: egp100);
    final analytics = GroupAnalyticsSummary(
      groupId: 'g1',
      groupName: 'Dahab',
      currency: CurrencyCode.egp,
      totalSpent: egp100,
      expenseCount: 1,
      topContributor: contrib,
      categoryBreakdown: const [cat],
      memberContributions: const [contrib],
      dailySpend: [daily],
    );
    expect(cat.props, hasLength(4));
    expect(contrib.props, hasLength(6));
    expect(daily.props, [now, egp100]);
    expect(analytics.props, hasLength(9));

    final signal = RealtimeChangeSignal(
      table: 'expenses',
      groupId: 'g1',
      recordId: 'e1',
      updatedAt: now,
    );
    expect(signal.props, ['expenses', 'g1', 'e1', now]);
    expect(SyncReport.empty(now).props, [0, 0, 0, 0, now]);
  });

  test('BLoC events expose stable value equality props', () {
    final group = Group(
      id: 'g1',
      name: 'Dahab',
      currency: CurrencyCode.egp,
      inviteCode: 'SPLIT-D1',
      members: const [],
      createdAt: now,
      updatedAt: now,
    );
    const receipt = ParsedReceipt(
      merchantName: 'Zooba',
      currency: CurrencyCode.egp,
      items: [
        ParsedReceiptItem(
          id: 'i1',
          name: 'Ful',
          quantity: 1,
          unitPriceMinorUnits: 5000,
          totalPriceMinorUnits: 5000,
        ),
      ],
      subtotalMinorUnits: 5000,
      taxMinorUnits: 0,
      serviceChargeMinorUnits: 0,
      discountMinorUnits: 0,
      grandTotalMinorUnits: 5000,
      confidenceScore: 0.99,
    );

    expect(
      SplitCanvasInitialized(group: group, receipt: receipt).props,
      hasLength(3),
    );
    expect(const SplitMemberSelected('m1').props, ['m1']);
    expect(const ItemMemberToggled(itemId: 'i1', memberId: 'm1').props, [
      'i1',
      'm1',
    ]);
    expect(const ItemAssignedToMember(itemId: 'i1', memberId: 'm1').props, [
      'i1',
      'm1',
    ]);
    expect(const ItemSplitAllToggled('i1').props, ['i1']);
    expect(
      const ItemEdited(itemId: 'i1', name: 'Ful', totalMinorUnits: 6000).props,
      ['i1', 'Ful', 6000],
    );
    expect(const TaxToggled().props, isEmpty);
    expect(const ServiceChargeToggled().props, isEmpty);
    expect(const SplitPayerChanged('m1').props, ['m1']);
    expect(const SplitCanvasConfirmed().props, isEmpty);

    expect(
      const ReceiptCameraScanRequested(defaultCurrency: CurrencyCode.egp).props,
      [CurrencyCode.egp],
    );
    expect(
      const ReceiptGalleryScanRequested(defaultCurrency: CurrencyCode.usd)
          .props,
      [CurrencyCode.usd],
    );
    expect(
      const ReceiptSampleDemoRequested(
        defaultCurrency: CurrencyCode.egp,
        isArabic: true,
      ).props,
      [CurrencyCode.egp, true],
    );
    expect(const ReceiptScannerReset().props, isEmpty);

    expect(const GroupsWatchStarted().props, isEmpty);
    expect(
      const GroupCreated(
        name: 'G',
        currency: CurrencyCode.egp,
        currentUserName: 'I',
        otherMemberNames: ['O'],
      ).props,
      hasLength(4),
    );
    expect(const GroupSoftDeleted('g1').props, ['g1']);
    expect(const DemoTripSeedRequested(isArabic: false).props, [false]);
    expect(const GroupDetailStarted('g1').props, ['g1']);
    expect(const GroupMemberAdded(groupId: 'g1', displayName: 'Omar').props, [
      'g1',
      'Omar',
    ]);
    expect(const GroupExpenseSoftDeleted('e1').props, ['e1']);

    expect(const AuthStarted().props, isEmpty);
    expect(const AuthSignInRequested(email: 'a@b.c', password: 'pw').props, [
      'a@b.c',
      'pw',
    ]);
    expect(
      const AuthSignUpRequested(
        email: 'a@b.c',
        password: 'pw',
        displayName: 'Islam',
      ).props,
      ['a@b.c', 'pw', 'Islam'],
    );
    expect(const AuthContinueAsGuestRequested().props, isEmpty);
    expect(const AuthSignOutRequested().props, isEmpty);
    expect(const AuthSessionExpired().props, isEmpty);

    expect(const SettlementWatchStarted('g1').props, ['g1']);
    expect(const SettlementViewModeToggled(showSimplified: false).props, [
      false,
    ]);
    expect(
      const SettlementRecorded(
        groupId: 'g1',
        fromMemberId: 'm2',
        toMemberId: 'm1',
        amount: egp100,
      ).props,
      ['g1', 'm2', 'm1', egp100],
    );

    expect(const SyncStarted().props, isEmpty);
    expect(const SyncTriggered().props, isEmpty);
    expect(const SyncConnectivityChanged(isOnline: true).props, [true]);
    expect(
      const SyncRealtimeEventReceived(
        RealtimeChangeSignal(table: 'expenses', groupId: 'g1'),
      ).props,
      hasLength(1),
    );
  });

  test('Core & feature domain use cases validate inputs cleanly', () async {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(
      const AddExpenseDraft(
        groupId: 'g1',
        title: 'Fallback',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: egp100,
        subtotalAmount: egp100,
        taxAmount: egp0,
        serviceAmount: egp0,
        discountAmount: egp0,
        splitType: ExpenseSplitType.equal,
        splits: [ExpenseSplitAllocation(memberId: 'm1', amount: egp100)],
      ),
    );
    expect(const NoParams().props, isEmpty);
    expect(const NetworkFailure('offline', code: 'net').props, [
      'offline',
      'net',
    ]);
    expect(const NetworkFailure('offline').toString(), contains('offline'));

    final settlement = Settlement(
      id: 's1',
      groupId: 'g1',
      fromMemberId: 'm2',
      toMemberId: 'm1',
      amount: egp100,
      settledAt: now,
      updatedAt: now,
    );
    expect(settlement.props, hasLength(8));

    final expenseRepo = _MockExpenseRepository();
    final addExpenseUseCase = AddManualExpenseUseCase(
      repository: expenseRepo,
      equalStrategy: const EqualSplitStrategy(),
      exactStrategy: const ExactAmountSplitStrategy(),
      percentageStrategy: const PercentageSplitStrategy(),
    );
    const baseParticipants = [
      SplitParticipantInput(memberId: 'm1'),
      SplitParticipantInput(memberId: 'm2'),
    ];
    final emptyTitle = await addExpenseUseCase(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: '   ',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: egp100,
        splitType: ExpenseSplitType.equal,
        participants: baseParticipants,
      ),
    );
    expect(emptyTitle.failureOrNull?.code, 'empty_expense_title');

    final zeroTotal = await addExpenseUseCase(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: 'Tea',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: egp0,
        splitType: ExpenseSplitType.equal,
        participants: baseParticipants,
      ),
    );
    expect(zeroTotal.failureOrNull?.code, 'non_positive_amount');

    const exactMismatchParams = AddManualExpenseParams(
      groupId: 'g1',
      title: 'Tea',
      category: ExpenseCategory.food,
      paidByMemberId: 'm1',
      totalAmount: egp100,
      splitType: ExpenseSplitType.exact,
      participants: [
        SplitParticipantInput(memberId: 'm1', exactMinorUnits: 4000),
        SplitParticipantInput(memberId: 'm2', exactMinorUnits: 4000),
      ],
    );
    expect(exactMismatchParams.props, hasLength(8));
    final exactMismatch = await addExpenseUseCase(exactMismatchParams);
    expect(exactMismatch.isFailure, isTrue);

    final pctMismatch = await addExpenseUseCase(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: 'Tea',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: egp100,
        splitType: ExpenseSplitType.percentage,
        participants: [
          SplitParticipantInput(memberId: 'm1', percentageBasisPoints: 5000),
          SplitParticipantInput(memberId: 'm2', percentageBasisPoints: 4000),
        ],
      ),
    );
    expect(pctMismatch.isFailure, isTrue);

    final fakeExpense = Expense(
      id: 'e1',
      groupId: 'g1',
      title: 'Tea',
      category: ExpenseCategory.food,
      paidByMemberId: 'm1',
      totalAmount: egp100,
      subtotalAmount: egp100,
      taxAmount: egp0,
      serviceAmount: egp0,
      discountAmount: egp0,
      splitType: ExpenseSplitType.itemized,
      splits: const [ExpenseSplitAllocation(memberId: 'm1', amount: egp100)],
      items: const [],
      incurredAt: now,
      updatedAt: now,
    );
    when(() => expenseRepo.addExpense(any()))
        .thenAnswer((_) async => Success(fakeExpense));
    final itemizedOk = await addExpenseUseCase(
      const AddManualExpenseParams(
        groupId: 'g1',
        title: 'Tea',
        category: ExpenseCategory.food,
        paidByMemberId: 'm1',
        totalAmount: egp100,
        splitType: ExpenseSplitType.itemized,
        participants: baseParticipants,
      ),
    );
    expect(itemizedOk.isSuccess, isTrue);

    final groupRepo = _MockGroupRepository();
    final createGroup = CreateGroupUseCase(groupRepo);
    const badGroupName = CreateGroupParams(
      name: '  ',
      currency: CurrencyCode.egp,
      currentUserName: 'Islam',
    );
    expect(badGroupName.props, hasLength(4));
    expect(
      (await createGroup(badGroupName)).failureOrNull?.code,
      'empty_group_name',
    );
    expect(
      (await createGroup(
        const CreateGroupParams(
          name: 'Trip',
          currency: CurrencyCode.egp,
          currentUserName: ' ',
        ),
      )).failureOrNull?.code,
      'empty_user_name',
    );

    final addMember = AddGroupMemberUseCase(groupRepo);
    const badMember = AddGroupMemberParams(groupId: 'g1', displayName: '   ');
    expect(badMember.props, ['g1', '   ']);
    expect(
      (await addMember(badMember)).failureOrNull?.code,
      'empty_member_name',
    );

    final settlementRepo = _MockSettlementRepository();
    final recordSettlement = RecordSettlementUseCase(settlementRepo);
    const sameMember = RecordSettlementParams(
      groupId: 'g1',
      fromMemberId: 'm1',
      toMemberId: 'm1',
      amount: egp100,
    );
    expect(sameMember.props, hasLength(4));
    expect(
      (await recordSettlement(sameMember)).failureOrNull?.code,
      'same_member_settlement',
    );
    expect(
      (await recordSettlement(
        const RecordSettlementParams(
          groupId: 'g1',
          fromMemberId: 'm1',
          toMemberId: 'm2',
          amount: egp0,
        ),
      )).failureOrNull?.code,
      'non_positive_settlement',
    );

    final exportRepo = _MockExportRepository();
    final shareUseCase = ShareExportFileUseCase(exportRepo);
    when(
      () => exportRepo.saveAndShareFile(
        bytes: any(named: 'bytes'),
        fileName: any(named: 'fileName'),
        mimeType: any(named: 'mimeType'),
        shareText: any(named: 'shareText'),
      ),
    ).thenAnswer((_) async => const Success('/tmp/report.pdf'));
    final shareResult = await shareUseCase(
      ShareExportFileParams(
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'report.pdf',
        mimeType: 'application/pdf',
        shareText: 'Summary',
      ),
    );
    expect(shareResult.valueOrNull, '/tmp/report.pdf');
  });
}
