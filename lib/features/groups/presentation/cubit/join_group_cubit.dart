import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/domain/usecases/join_group_by_invite_code_use_case.dart';

/// Lifecycle status for [JoinGroupCubit].
enum JoinGroupStatus {
  /// Ready for user confirmation.
  idle,

  /// Joining group via RPC or local lookup.
  joining,

  /// Joined successfully; `groupId` is populated.
  joined,

  /// Join failed with [JoinGroupState.failure].
  failure,
}

/// Immutable state for [JoinGroupCubit].
final class JoinGroupState extends Equatable {
  /// Creates a [JoinGroupState].
  const new({
    this.status = JoinGroupStatus.idle,
    this.joinedGroupId,
    this.failure,
  });

  /// Current status.
  final JoinGroupStatus status;

  /// Resolved group UUID after joining.
  final String? joinedGroupId;

  /// Failure returned when join fails.
  final Failure? failure;

  @override
  List<Object?> get props => [status, joinedGroupId, failure];
}

/// Handles single-action invite-code joining from `smartsplit://join/:code`.
final class JoinGroupCubit extends Cubit<JoinGroupState> {
  /// Creates a [JoinGroupCubit].
  new(this._joinGroup) : super(const JoinGroupState());

  final JoinGroupByInviteCodeUseCase _joinGroup;

  /// Attempts to join the group identified by [inviteCode].
  Future<void> join({required String inviteCode, String? displayName}) async {
    if (state.status == JoinGroupStatus.joining) {
      return;
    }
    emit(const JoinGroupState(status: JoinGroupStatus.joining));
    final result = await _joinGroup(
      JoinGroupParams(inviteCode: inviteCode, displayName: displayName),
    );
    switch (result) {
      case Success<String>(:final value):
        emit(
          JoinGroupState(status: JoinGroupStatus.joined, joinedGroupId: value),
        );
      case Err<String>(:final failure):
        emit(JoinGroupState(status: JoinGroupStatus.failure, failure: failure));
    }
  }
}
