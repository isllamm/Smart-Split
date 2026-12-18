import 'package:equatable/equatable.dart';

/// Immutable domain entity representing the currently active local or cloud
/// user session.
final class AuthUser extends Equatable {
  /// Creates an [AuthUser].
  const new({
    required this.id,
    required this.isGuest,
    this.email,
    this.displayName,
  });

  /// Sentinel offline guest user before signing in with Supabase Auth.
  static const AuthUser guest = AuthUser(
    id: 'local-guest',
    isGuest: true,
    displayName: 'Guest',
  );

  /// User UUID from Supabase Auth (or `'local-guest'` in offline mode).
  final String id;

  /// Whether this session is operating strictly offline without cloud auth.
  final bool isGuest;

  /// Verified email address when authenticated.
  final String? email;

  /// Optional display name shown in group profiles and account UI.
  final String? displayName;

  @override
  List<Object?> get props => [id, isGuest, email, displayName];
}
