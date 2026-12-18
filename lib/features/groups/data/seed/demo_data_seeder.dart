import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/money.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_allocation.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/expenses/domain/usecases/add_manual_expense_use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/usecases/create_group_use_case.dart';

/// Seeds a realistic multi-payer sample trip into local storage strictly on
/// explicit user action so reviewers can inspect live debt simplification.
class DemoDataSeeder {
  /// Creates a [DemoDataSeeder].
  const new({
    required this._createGroupUseCase,
    required this._addManualExpenseUseCase,
  });

  final CreateGroupUseCase _createGroupUseCase;
  final AddManualExpenseUseCase _addManualExpenseUseCase;

  /// Creates the "Dahab Trip 2026" sample group with 4 multi-payer expenses.
  Future<Result<Group>> seedSampleTrip({required bool isArabic}) async {
    final groupResult = await _createGroupUseCase(
      CreateGroupParams(
        name: isArabic ? 'رحلة دهب ٢٠٢٦' : 'Dahab Trip 2026',
        currency: CurrencyCode.egp,
        currentUserName: isArabic ? 'إسلام' : 'Islam',
        otherMemberNames: isArabic
            ? const ['عمر', 'سارة', 'نور']
            : const ['Omar', 'Sara', 'Nour'],
      ),
    );

    if (groupResult is Err<Group>) {
      return groupResult;
    }
    final group = (groupResult as Success<Group>).value;
    final m1 = group.members[0].id; // Islam
    final m2 = group.members[1].id; // Omar
    final m3 = group.members[2].id; // Sara
    final m4 = group.members[3].id; // Nour
    final allParticipants = [
      SplitParticipantInput(memberId: m1),
      SplitParticipantInput(memberId: m2),
      SplitParticipantInput(memberId: m3),
      SplitParticipantInput(memberId: m4),
    ];

    final samples = [
      AddManualExpenseParams(
        groupId: group.id,
        title: isArabic ? 'كامب بلو لاجون' : 'Blue Lagoon Camp',
        category: ExpenseCategory.accommodation,
        paidByMemberId: m1,
        totalAmount: const Money(
          minorUnits: 240000,
          currency: CurrencyCode.egp,
        ),
        splitType: ExpenseSplitType.equal,
        participants: allParticipants,
      ),
      AddManualExpenseParams(
        groupId: group.id,
        title: isArabic ? 'تذاكر جوباص' : 'GoBus Tickets',
        category: ExpenseCategory.transport,
        paidByMemberId: m2,
        totalAmount: const Money(
          minorUnits: 120000,
          currency: CurrencyCode.egp,
        ),
        splitType: ExpenseSplitType.equal,
        participants: allParticipants,
      ),
      AddManualExpenseParams(
        groupId: group.id,
        title: isArabic ? 'عشا مشويات دهب' : 'Dahab Seafood Dinner',
        category: ExpenseCategory.food,
        paidByMemberId: m3,
        totalAmount: const Money(minorUnits: 88000, currency: CurrencyCode.egp),
        splitType: ExpenseSplitType.equal,
        participants: allParticipants,
      ),
      AddManualExpenseParams(
        groupId: group.id,
        title: isArabic
            ? 'رحلة سنوركلينج الثري بولز'
            : 'Three Pools Snorkeling',
        category: ExpenseCategory.activities,
        paidByMemberId: m4,
        totalAmount: const Money(minorUnits: 60000, currency: CurrencyCode.egp),
        splitType: ExpenseSplitType.equal,
        participants: [
          SplitParticipantInput(memberId: m1),
          SplitParticipantInput(memberId: m2),
          SplitParticipantInput(memberId: m4),
        ],
      ),
    ];

    for (final expense in samples) {
      await _addManualExpenseUseCase(expense);
    }

    return Success(group);
  }
}
