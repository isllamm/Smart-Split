import 'dart:async';

import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

/// Thin wrapper over Supabase GoTrue auth operations.
abstract interface class AuthRemoteDataSource {
  /// Whether a live Supabase client is configured.
  bool get isConfigured;

  /// Current authenticated user, or `null` when signed out.
  AuthUser? get currentUser;

  /// Streams auth user transitions (`null` when signed out).
  Stream<AuthUser?> watchAuthState();

  /// Signs in with email and password.
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Creates a new user account with email and password.
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs out from the active Supabase session.
  Future<void> signOut();
}

/// Default implementation backed by an optional [supa.SupabaseClient].
class SupabaseAuthDataSource implements AuthRemoteDataSource {
  /// Creates a [SupabaseAuthDataSource].
  const new(this._supabaseClient);

  final supa.SupabaseClient? _supabaseClient;

  @override
  bool get isConfigured => _supabaseClient != null;

  @override
  AuthUser? get currentUser {
    final user = _supabaseClient?.auth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Stream<AuthUser?> watchAuthState() {
    final client = _supabaseClient;
    if (client == null) {
      return const Stream<AuthUser?>.empty();
    }
    return client.auth.onAuthStateChange.map((state) {
      final user = state.session?.user;
      return user == null ? null : _mapUser(user);
    });
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const supa.AuthException('Sign-in succeeded without a user.');
    }
    return _mapUser(user);
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: displayName == null ? null : {'display_name': displayName},
    );
    final user = response.user;
    if (user == null) {
      throw const supa.AuthException(
        'Check your email to confirm your account before signing in.',
      );
    }
    return _mapUser(user);
  }

  @override
  Future<void> signOut() async {
    final client = _supabaseClient;
    if (client == null) {
      return;
    }
    await client.auth.signOut();
  }

  supa.SupabaseClient _requireClient() {
    final client = _supabaseClient;
    if (client == null) {
      throw const supa.AuthException(
        'Supabase is not configured. Continue offline as Guest or provide '
        'SUPABASE_URL & SUPABASE_PUBLISHABLE_KEY via --dart-define.',
      );
    }
    return client;
  }

  static AuthUser _mapUser(supa.User user) {
    final email = user.email;
    final fallbackName = email != null && email.contains('@')
        ? email.split('@').first
        : null;
    final rawName = user.userMetadata?['display_name'];
    final displayName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : fallbackName;
    return AuthUser(
      id: user.id,
      isGuest: false,
      email: email,
      displayName: displayName,
    );
  }
}
