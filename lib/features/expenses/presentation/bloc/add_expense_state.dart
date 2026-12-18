import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_category.dart';
import 'package:smart_split/features/expenses/domain/entities/expense_split_type.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';

/// Submission lifecycle status for `AddExpenseBloc`.
enum AddExpenseStatus {
  /// User is editing fields.
  editing,

  /// Persisting expense to Drift.
  submitting,

  /// Expense saved cleanly.
  submitted,

  /// Validation or persistence failure.
  failure,
}

/// Immutable form state for `AddExpenseBloc`.
final class AddExpenseState extends Equatable {
  /// Creates an [AddExpenseState].
  const new({
    this.groupId = '',
    this.currency = CurrencyCode.egp,
    this.members = const [],
    this.title = '',
    this.amountText = '',
    this.category = ExpenseCategory.food,
    this.paidByMemberId = '',
    this.splitType = ExpenseSplitType.equal,
    this.includedMemberIds = const {},
    this.memberCustomInputs = const {},
    this.status = AddExpenseStatus.editing,
    this.failure,
  });

  /// Target group UUID.
  final String groupId;

  /// Group currency.
  final CurrencyCode currency;

  /// Available group members.
  final List<GroupMember> members;

  /// Current expense title.
  final String title;

  /// Current raw amount string.
  final String amountText;

  /// Selected spending category.
  final ExpenseCategory category;

  /// Member ID of the payer.
  final String paidByMemberId;

  /// Selected split method.
  final ExpenseSplitType splitType;

  /// Member IDs participating in the split.
  final Set<String> includedMemberIds;

  /// Raw custom inputs keyed by member ID (for exact / percentage splits).
  final Map<String, String> memberCustomInputs;

  /// Current form status.
  final AddExpenseStatus status;

  /// Validation or storage failure, if any.
  final Failure? failure;

  /// Returns a copy with overridden fields.
  AddExpenseState copyWith({
    String? groupId,
    CurrencyCode? currency,
    List<GroupMember>? members,
    String? title,
    String? amountText,
    ExpenseCategory? category,
    String? paidByMemberId,
    ExpenseSplitType? splitType,
    Set<String>? includedMemberIds,
    Map<String, String>? memberCustomInputs,
    AddExpenseStatus? status,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AddExpenseState(
      groupId: groupId ?? this.groupId,
      currency: currency ?? this.currency,
      members: members ?? this.members,
      title: title ?? this.title,
      amountText: amountText ?? this.amountText,
      category: category ?? this.category,
      paidByMemberId: paidByMemberId ?? this.paidByMemberId,
      splitType: splitType ?? this.splitType,
      includedMemberIds: includedMemberIds ?? this.includedMemberIds,
      memberCustomInputs: memberCustomInputs ?? this.memberCustomInputs,
      status: status ?? this.status,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    groupId,
    currency,
    members,
    title,
    amountText,
    category,
    paidByMemberId,
    splitType,
    includedMemberIds,
    memberCustomInputs,
    status,
    failure,
  ];
}
