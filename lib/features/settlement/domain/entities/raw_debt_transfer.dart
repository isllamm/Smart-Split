import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';

/// Bilateral pairwise debt edge prior to global Minimum Cash Flow
/// simplification.
final class RawDebtTransfer extends Equatable {
  /// Creates a [RawDebtTransfer].
  const new({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });

  /// Member who owes money.
  final String fromMemberId;

  /// Member who is owed money.
  final String toMemberId;

  /// Bilateral owed amount.
  final Money amount;

  @override
  List<Object?> get props => [fromMemberId, toMemberId, amount];
}
