import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/auth/data/datasources/supabase_auth_datasource.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:uuid/uuid.dart';

/// Concrete [AuthRepository] backed by Supabase Auth and Drift guest migration.
final class AuthRepositoryImpl implements AuthRepository {
  /// Creates an [AuthRepositoryImpl].
  const new({
    required this._remoteDataSource,
    required this._groupsDao,
    required this._uuid,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final GroupsDao _groupsDao;
  final Uuid _uuid;

  @override
  bool get isCloudConfigured => _remoteDataSource.isConfigured;

  @override
  AuthUser? get currentUser => _remoteDataSource.currentUser;

  @override
  Stream<AuthUser?> watchAuthState() => _remoteDataSource.watchAuthState();

  @override
  Future<Result<AuthUser>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remoteDataSource.signInWithEmail(
        email: email,
        password: password,
      );
      return Success(user);
    } on AuthException catch (error) {
      return Err(AuthFailure(error.message, code: error.code));
    } on Object catch (error) {
      return Err(NetworkFailure('Sign-in failed: $error'));
    }
  }

  @override
  Future<Result<AuthUser>> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final user = await _remoteDataSource.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      return Success(user);
    } on AuthException catch (error) {
      return Err(AuthFailure(error.message, code: error.code));
    } on Object catch (error) {
      return Err(NetworkFailure('Sign-up failed: $error'));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _remoteDataSource.signOut();
      return const Success(null);
    } on AuthException catch (error) {
      return Err(AuthFailure(error.message, code: error.code));
    } on Object catch (error) {
      return Err(NetworkFailure('Sign-out failed: $error'));
    }
  }

  @override
  Future<Result<int>> linkGuestDataToUser({
    required String userId,
    String? displayName,
  }) async {
    try {
      final count = await _groupsDao.claimGuestRecordsForUser(
        userId: userId,
        displayName: displayName,
        now: DateTime.now().toUtc(),
        nextUuid: _uuid.v4,
      );
      return Success(count);
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to migrate guest data: $error'));
    }
  }
}
