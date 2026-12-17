import 'package:equatable/equatable.dart';
import 'package:smart_split/core/domain/failure.dart';

/// Discriminated union representing either a [Success] value of type [T]
/// or a domain [Err] wrapping a [Failure].
sealed class Result<T> extends Equatable {
  const new();

  /// Returns `true` when this result holds a [Success] value.
  bool get isSuccess => this is Success<T>;

  /// Returns `true` when this result holds an [Err] failure.
  bool get isFailure => this is Err<T>;

  /// Returns the wrapped value if [Success], otherwise `null`.
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    Err<T>() => null,
  };

  /// Returns the wrapped [Failure] if [Err], otherwise `null`.
  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    Err<T>(:final failure) => failure,
  };

  /// Transforms both branches into a single value of type [R].
  R fold<R>(
    R Function(Failure failure) onFailure,
    R Function(T value) onSuccess,
  ) => switch (this) {
    Success<T>(:final value) => onSuccess(value),
    Err<T>(:final failure) => onFailure(failure),
  };
}

/// Successful [Result] containing [value].
final class Success<T> extends Result<T> {
  /// Creates a [Success] wrapping [value].
  const new(this.value);

  /// The successful domain output.
  final T value;

  @override
  List<Object?> get props => [value];
}

/// Failed [Result] containing [failure].
final class Err<T> extends Result<T> {
  /// Creates an [Err] wrapping [failure].
  const new(this.failure);

  /// The typed domain failure.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
