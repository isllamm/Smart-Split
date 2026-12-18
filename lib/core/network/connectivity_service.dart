import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';

/// Abstraction monitoring network reachability so `SyncBloc` stays fully
/// testable without platform channels.
abstract interface class ConnectivityService {
  /// Returns `true` when the device currently has an active network interface.
  Future<bool> get isOnline;

  /// Emits `true` when connectivity is available and `false` when offline.
  Stream<bool> get onConnectivityChanged;
}

/// Platform implementation backed by `connectivity_plus` v7.
class ConnectivityPlusService implements ConnectivityService {
  /// Creates a [ConnectivityPlusService].
  new({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> get isOnline async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  @override
  Stream<bool> get onConnectivityChanged {
    try {
      return _connectivity.onConnectivityChanged.map(_hasConnection).distinct();
    } on MissingPluginException {
      return const Stream<bool>.empty();
    } on PlatformException {
      return const Stream<bool>.empty();
    }
  }

  static bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }
}

/// Deterministic connectivity stub used in widget and offline tests.
class AlwaysOnlineConnectivityService implements ConnectivityService {
  /// Creates an [AlwaysOnlineConnectivityService].
  const new();

  @override
  Future<bool> get isOnline => Future<bool>.syncValue(true);

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}
