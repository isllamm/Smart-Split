import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';

/// Domain contract for authentication and guest-to-account migration.
abstract interface class AuthRepository {
  /// Whether a live Supabase backend is configured in the current build.
  bool get isCloudConfigured;

  /// Currently active [AuthUser] (`null` when signed out / guest mode).
  AuthUser? get currentUser;

  /// Reactive stream emitting auth state changes (`null` when signed out).
  Stream<AuthUser?> watchAuthState();

  /// Authenticates an existing account with email and password.
  Future<Result<AuthUser>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Registers a new account with email, password, and optional [displayName].
  Future<Result<AuthUser>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs out from Supabase Auth and returns the device to guest mode.
  Future<Result<void>> signOut();

  /// Attaches offline guest groups and current-user member rows to [userId]
  /// and enqueues outbox upserts for cloud sync. Returns migrated group count.
  Future<Result<int>> linkGuestDataToUser({
    required String userId,
    String? displayName,
  });
}
