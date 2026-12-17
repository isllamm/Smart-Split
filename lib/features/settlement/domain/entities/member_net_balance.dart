import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';

/// Net financial position of a group member.
///
/// Positive [netBalance] indicates the member is owed money (creditor).
/// Negative [netBalance] indicates the member owes money (debtor).
final class MemberNetBalance extends Equatable {
  /// Creates a [MemberNetBalance].
  const new({required this.memberId, required this.netBalance});

  /// Member identifier.
  final String memberId;

  /// Net balance in minor units (`paid - owed + settlementsPaid - received`).
  final Money netBalance;

  @override
  List<Object?> get props => [memberId, netBalance];
}
