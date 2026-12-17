import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/result.dart';

/// Asynchronous single-responsibility domain use case contract.
abstract interface class UseCase<Output, Input> {
  /// Executes the use case with [params] and returns a typed [Result].
  Future<Result<Output>> call(Input params);
}

/// Synchronous single-responsibility domain use case contract.
abstract interface class SyncUseCase<Output, Input> {
  /// Executes the use case synchronously with [params].
  Result<Output> call(Input params);
}

/// Parameter placeholder for use cases that require no arguments.
final class NoParams extends Equatable {
  /// Creates a [NoParams] instance.
  const new();

  @override
  List<Object?> get props => [];
}
