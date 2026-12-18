import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';

/// Lifecycle status for `AuthBloc`.
enum AuthStatus {
  /// Operating offline in local guest mode without cloud sync.
  guest,

  /// Processing sign-in, sign-up, or sign-out.
  authenticating,

  /// Authenticated with Supabase Auth.
  authenticated,

  /// Last auth action failed; existing session details remain intact.
  failure,
}

/// Immutable state for `AuthBloc`.
final class AuthState extends Equatable {
  /// Creates an [AuthState].
  const new({
    this.status = AuthStatus.guest,
    this.user = AuthUser.guest,
    this.isCloudConfigured = false,
    this.migratedGroupsCount = 0,
    this.failure,
  });

  /// Current session lifecycle status.
  final AuthStatus status;

  /// Active user (or [AuthUser.guest] while offline).
  final AuthUser user;

  /// Whether a live Supabase backend is configured.
  final bool isCloudConfigured;

  /// Number of local guest groups linked on the most recent sign-in.
  final int migratedGroupsCount;

  /// Latest authentication failure, if any.
  final Failure? failure;

  /// Returns a copy with overridden properties.
  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool? isCloudConfigured,
    int? migratedGroupsCount,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isCloudConfigured: isCloudConfigured ?? this.isCloudConfigured,
      migratedGroupsCount: migratedGroupsCount ?? this.migratedGroupsCount,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    user,
    isCloudConfigured,
    migratedGroupsCount,
    failure,
  ];
}
