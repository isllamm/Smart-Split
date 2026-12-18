import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/repositories/auth_repository.dart';

/// Watches authentication session changes from [AuthRepository].
class WatchAuthStateUseCase {
  /// Creates a [WatchAuthStateUseCase].
  const new(this._repository);

  final AuthRepository _repository;

  /// Whether cloud authentication is available in this runtime.
  bool get isCloudConfigured => _repository.isCloudConfigured;

  /// Returns the current authenticated user, or `null` if in guest mode.
  AuthUser? get currentUser => _repository.currentUser;

  /// Streams authentication changes (`null` indicates signed-out / guest).
  Stream<AuthUser?> call() => _repository.watchAuthState();
}
