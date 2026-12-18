import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/settlement/domain/entities/member_net_balance.dart';
import 'package:smart_split/features/settlement/domain/entities/simplified_transfer.dart';
import 'package:smart_split/features/settlement/domain/services/debt_simplifier.dart';

/// Synchronous use case simplifying net member balances into minimal transfers.
final class SimplifyGroupDebtsUseCase
    implements SyncUseCase<List<SimplifiedTransfer>, List<MemberNetBalance>> {
  /// Creates a [SimplifyGroupDebtsUseCase].
  const new(this._simplifier);

  final DebtSimplifier _simplifier;

  @override
  Result<List<SimplifiedTransfer>> call(List<MemberNetBalance> params) =>
      _simplifier.simplify(params);
}
