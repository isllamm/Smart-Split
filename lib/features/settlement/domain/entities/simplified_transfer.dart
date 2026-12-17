import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/money.dart';

/// Directed settlement transfer produced by `DebtSimplifier`.
final class SimplifiedTransfer extends Equatable {
  /// Creates a [SimplifiedTransfer] from [fromMemberId] to [toMemberId].
  const new({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });

  /// Debtor member who sends [amount].
  final String fromMemberId;

  /// Creditor member who receives [amount].
  final String toMemberId;

  /// Strictly positive settlement transfer amount.
  final Money amount;

  @override
  List<Object?> get props => [fromMemberId, toMemberId, amount];
}
