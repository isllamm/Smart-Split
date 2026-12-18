import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';

/// Input parameters for [CreateGroupUseCase].
final class CreateGroupParams extends Equatable {
  /// Creates [CreateGroupParams].
  const new({
    required this.name,
    required this.currency,
    required this.currentUserName,
    this.otherMemberNames = const [],
  });

  /// Group display name.
  final String name;

  /// Ledger currency for the group.
  final CurrencyCode currency;

  /// Display name of the current local user.
  final String currentUserName;

  /// Additional initial participant names.
  final List<String> otherMemberNames;

  @override
  List<Object?> get props => [
    name,
    currency,
    currentUserName,
    otherMemberNames,
  ];
}

/// Validates and creates a new expense-splitting [Group].
class CreateGroupUseCase implements UseCase<Group, CreateGroupParams> {
  /// Creates a [CreateGroupUseCase].
  const new(this._repository);

  final GroupRepository _repository;

  @override
  Future<Result<Group>> call(CreateGroupParams params) {
    final trimmedName = params.name.trim();
    final trimmedUser = params.currentUserName.trim();
    if (trimmedName.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Group name cannot be empty.',
            code: 'empty_group_name',
          ),
        ),
      );
    }
    if (trimmedUser.isEmpty) {
      return Future.syncValue(
        const Err(
          ValidationFailure(
            'Your display name cannot be empty.',
            code: 'empty_user_name',
          ),
        ),
      );
    }

    final cleanOthers = params.otherMemberNames
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList(growable: false);

    return _repository.createGroup(
      name: trimmedName,
      currency: params.currency,
      currentUserName: trimmedUser,
      otherMemberNames: cleanOthers,
    );
  }
}
