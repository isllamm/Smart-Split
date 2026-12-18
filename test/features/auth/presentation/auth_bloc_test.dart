import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/core/domain/use_case.dart';
import 'package:smart_split/features/auth/domain/entities/auth_user.dart';
import 'package:smart_split/features/auth/domain/usecases/link_guest_data_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_in_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/sign_up_use_case.dart';
import 'package:smart_split/features/auth/domain/usecases/watch_auth_state_use_case.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_event.dart';
import 'package:smart_split/features/auth/presentation/bloc/auth_state.dart';

class _MockWatchAuthState extends Mock implements WatchAuthStateUseCase;

class _MockSignIn extends Mock implements SignInUseCase;

class _MockSignUp extends Mock implements SignUpUseCase;

class _MockSignOut extends Mock implements SignOutUseCase;

class _MockLinkGuestData extends Mock implements LinkGuestDataUseCase;

void main() {
  late _MockWatchAuthState watchAuthState;
  late _MockSignIn signIn;
  late _MockSignUp signUp;
  late _MockSignOut signOut;
  late _MockLinkGuestData linkGuestData;

  const user = AuthUser(
    id: 'user-123',
    isGuest: false,
    email: 'islam@example.com',
    displayName: 'Islam',
  );

  setUpAll(() {
    registerFallbackValue(
      const SignInParams(email: 'a@b.c', password: '123456'),
    );
    registerFallbackValue(
      const SignUpParams(email: 'a@b.c', password: '123456'),
    );
    registerFallbackValue(const NoParams());
    registerFallbackValue(const LinkGuestDataParams(userId: 'u1'));
  });

  setUp(() {
    watchAuthState = _MockWatchAuthState();
    signIn = _MockSignIn();
    signUp = _MockSignUp();
    signOut = _MockSignOut();
    linkGuestData = _MockLinkGuestData();

    when(() => watchAuthState.isCloudConfigured).thenReturn(true);
    when(() => watchAuthState.currentUser).thenReturn(null);
    when(() => watchAuthState())
        .thenAnswer((_) => const Stream<AuthUser?>.empty());
  });

  AuthBloc buildBloc() => AuthBloc(
    watchAuthState: watchAuthState,
    signIn: signIn,
    signUp: signUp,
    signOut: signOut,
    linkGuestData: linkGuestData,
  );

  blocTest<AuthBloc, AuthState>(
    'signs in, links guest groups, and emits migratedGroupsCount',
    build: () {
      when(() => signIn(any())).thenAnswer((_) async => const Success(user));
      when(() => linkGuestData(any()))
          .thenAnswer((_) async => const Success(2));
      return buildBloc();
    },
    act: (bloc) => bloc.add(
      const AuthSignInRequested(
        email: 'islam@example.com',
        password: 'password123',
      ),
    ),
    expect: () => [
      const AuthState(
        status: AuthStatus.authenticating,
        isCloudConfigured: true,
      ),
      const AuthState(
        status: AuthStatus.authenticated,
        user: user,
        isCloudConfigured: true,
        migratedGroupsCount: 2,
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits failure when SignInUseCase rejects credentials',
    build: () {
      when(() => signIn(any())).thenAnswer(
        (_) async => const Err(
          AuthFailure('Invalid login credentials', code: 'invalid_credentials'),
        ),
      );
      return buildBloc();
    },
    act: (bloc) => bloc.add(
      const AuthSignInRequested(
        email: 'islam@example.com',
        password: 'wrongpassword',
      ),
    ),
    expect: () => [
      const AuthState(
        status: AuthStatus.authenticating,
        isCloudConfigured: true,
      ),
      const AuthState(
        status: AuthStatus.failure,
        isCloudConfigured: true,
        failure: AuthFailure(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'signs out cleanly and returns to offline guest mode',
    seed: () => const AuthState(
      status: AuthStatus.authenticated,
      user: user,
      isCloudConfigured: true,
      migratedGroupsCount: 2,
    ),
    build: () {
      when(() => signOut(any())).thenAnswer((_) async => const Success(null));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AuthSignOutRequested()),
    expect: () => [const AuthState(isCloudConfigured: true)],
  );

  blocTest<AuthBloc, AuthState>(
    'handles AuthSessionExpired by falling back to guest with failure banner',
    seed: () => const AuthState(
      status: AuthStatus.authenticated,
      user: user,
      isCloudConfigured: true,
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(const AuthSessionExpired()),
    expect: () => [
      const AuthState(
        isCloudConfigured: true,
        failure: AuthFailure(
          'Your session expired. Please sign in again.',
          code: 'session_expired',
        ),
      ),
    ],
  );
}
