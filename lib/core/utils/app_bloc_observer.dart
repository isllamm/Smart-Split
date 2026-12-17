import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

/// Global [BlocObserver] logging transitions and errors in debug builds.
final class AppBlocObserver extends BlocObserver {
  /// Creates an [AppBlocObserver].
  const new();

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    developer.log(
      '${bloc.runtimeType}: ${change.currentState} -> ${change.nextState}',
      name: 'BLoC',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    developer.log(
      '${bloc.runtimeType} error: $error',
      name: 'BLoC',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }
}
