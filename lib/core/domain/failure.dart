import 'package:equatable/equatable.dart';

/// Base sealed failure hierarchy returned across domain boundaries instead of
/// throwing raw exceptions to the presentation layer.
sealed class Failure extends Equatable {
  /// Creates a domain [Failure] with a human-readable [message] and optional
  /// diagnostic [code].
  const new(this.message, {this.code});

  /// Human-readable error description.
  final String message;

  /// Optional machine-readable error code.
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

/// Failure indicating invalid domain input or violated financial invariants.
final class ValidationFailure extends Failure {
  /// Creates a [ValidationFailure].
  const new(super.message, {super.code});
}

/// Failure originating from local SQLite/Drift persistence.
final class StorageFailure extends Failure {
  /// Creates a [StorageFailure].
  const new(super.message, {super.code});
}

/// Failure originating from network connectivity or remote API errors.
final class NetworkFailure extends Failure {
  /// Creates a [NetworkFailure].
  const new(super.message, {super.code});
}

/// Failure produced when AI receipt parsing cannot extract valid line items.
final class ReceiptParseFailure extends Failure {
  /// Creates a [ReceiptParseFailure].
  const new(super.message, {super.code});
}

/// Failure originating from authentication or session authorization checks.
final class AuthFailure extends Failure {
  /// Creates an [AuthFailure].
  const new(super.message, {super.code});
}
