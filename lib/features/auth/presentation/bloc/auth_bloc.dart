import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/usecases/link_guest_data_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_up_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/watch_auth_state_use_case.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_event.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_state.dart';

/// App-wide BLoC managing guest mode, Supabase Auth lifecycle, and automatic
/// guest-to-account Drift group migration upon sign-in.
final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// Creates an [AuthBloc].
  new({
    required this._watchAuthState,
    required this._signIn,
    required this._signUp,
    required this._signOut,
    required this._linkGuestData,
  }) : super(AuthState(isCloudConfigured: _watchAuthState.isCloudConfigured)) {
    on<AuthStarted>(_onStarted, transformer: restartable());
    on<AuthSignInRequested>(_onSignInRequested, transformer: droppable());
    on<AuthSignUpRequested>(_onSignUpRequested, transformer: droppable());
    on<AuthContinueAsGuestRequested>(_onContinueAsGuest);
    on<AuthSignOutRequested>(_onSignOutRequested, transformer: droppable());
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final WatchAuthStateUseCase _watchAuthState;
  final SignInUseCase _signIn;
  final SignUpUseCase _signUp;
  final SignOutUseCase _signOut;
  final LinkGuestDataUseCase _linkGuestData;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    final existing = _watchAuthState.currentUser;
    if (existing != null) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: existing,
          isCloudConfigured: _watchAuthState.isCloudConfigured,
          clearFailure: true,
        ),
      );
    } else {
      emit(
        state.copyWith(
          status: AuthStatus.guest,
          user: AuthUser.guest,
          isCloudConfigured: _watchAuthState.isCloudConfigured,
          clearFailure: true,
        ),
      );
    }

    await emit.forEach<AuthUser?>(
      _watchAuthState(),
      onData: (user) {
        if (user == null) {
          return state.copyWith(
            status: AuthStatus.guest,
            user: AuthUser.guest,
            clearFailure: true,
          );
        }
        return state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearFailure: true,
        );
      },
      onError: (error, _) => state.copyWith(
        status: AuthStatus.failure,
        failure: AuthFailure('Auth stream error: $error'),
      ),
    );
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AuthStatus.authenticating,
        migratedGroupsCount: 0,
        clearFailure: true,
      ),
    );

    final result = await _signIn(
      SignInParams(email: event.email, password: event.password),
    );
    await _handleAuthResult(result, emit);
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AuthStatus.authenticating,
        migratedGroupsCount: 0,
        clearFailure: true,
      ),
    );

    final result = await _signUp(
      SignUpParams(
        email: event.email,
        password: event.password,
        displayName: event.displayName,
      ),
    );
    await _handleAuthResult(result, emit);
  }

  Future<void> _handleAuthResult(
    Result<AuthUser> result,
    Emitter<AuthState> emit,
  ) async {
    switch (result) {
      case Success<AuthUser>(:final value):
        final migration = await _linkGuestData(
          LinkGuestDataParams(userId: value.id, displayName: value.displayName),
        );
        final migratedCount = switch (migration) {
          Success<int>(value: final count) => count,
          Err<int>() => 0,
        };
        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            user: value,
            migratedGroupsCount: migratedCount,
            clearFailure: true,
          ),
        );
      case Err<AuthUser>(:final failure):
        emit(state.copyWith(status: AuthStatus.failure, failure: failure));
    }
  }

  void _onContinueAsGuest(
    AuthContinueAsGuestRequested event,
    Emitter<AuthState> emit,
  ) {
    emit(
      state.copyWith(
        status: AuthStatus.guest,
        user: AuthUser.guest,
        clearFailure: true,
      ),
    );
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _signOut(const NoParams());
    switch (result) {
      case Success<void>():
        emit(
          state.copyWith(
            status: AuthStatus.guest,
            user: AuthUser.guest,
            migratedGroupsCount: 0,
            clearFailure: true,
          ),
        );
      case Err<void>(:final failure):
        emit(state.copyWith(status: AuthStatus.failure, failure: failure));
    }
  }

  void _onSessionExpired(AuthSessionExpired event, Emitter<AuthState> emit) {
    emit(
      state.copyWith(
        status: AuthStatus.guest,
        user: AuthUser.guest,
        failure: const AuthFailure(
          'Your session expired. Please sign in again.',
          code: 'session_expired',
        ),
      ),
    );
  }
}
