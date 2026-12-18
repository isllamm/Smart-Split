import 'package:equatable/equatable.dart';

/// Base sealed event class for `AuthBloc`.
sealed class AuthEvent extends Equatable {
  /// Creates an [AuthEvent].
  const new();

  @override
  List<Object?> get props => const [];
}

/// Initializes auth session observation from Supabase Auth.
final class AuthStarted extends AuthEvent {
  /// Creates an [AuthStarted] event.
  const new();
}

/// Requests email/password sign-in.
final class AuthSignInRequested extends AuthEvent {
  /// Creates an [AuthSignInRequested] event.
  const new({required this.email, required this.password});

  /// Account email address.
  final String email;

  /// Account password.
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Requests creating a new email/password account.
final class AuthSignUpRequested extends AuthEvent {
  /// Creates an [AuthSignUpRequested] event.
  const new({required this.email, required this.password, this.displayName});

  /// Account email address.
  final String email;

  /// Account password.
  final String password;

  /// Optional display name shown in groups.
  final String? displayName;

  @override
  List<Object?> get props => [email, password, displayName];
}

/// Explicitly continues using Smart Split in offline guest mode.
final class AuthContinueAsGuestRequested extends AuthEvent {
  /// Creates an [AuthContinueAsGuestRequested] event.
  const new();
}

/// Requests signing out of the current cloud session.
final class AuthSignOutRequested extends AuthEvent {
  /// Creates an [AuthSignOutRequested] event.
  const new();
}

/// Notifies `AuthBloc` that the current remote session has expired.
final class AuthSessionExpired extends AuthEvent {
  /// Creates an [AuthSessionExpired] event.
  const new();
}
