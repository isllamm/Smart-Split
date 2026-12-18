import 'package:equatable/equatable.dart';

/// Lightweight notification emitted by Supabase Realtime Postgres Changes.
final class RealtimeChangeSignal extends Equatable {
  /// Creates a [RealtimeChangeSignal].
  const new({
    required this.table,
    required this.groupId,
    this.recordId,
    this.updatedAt,
  });

  /// Source Postgres table name (`expenses`, `settlements`, etc.).
  final String table;

  /// Group UUID owning the changed record.
  final String groupId;

  /// Changed row UUID when available in the event payload.
  final String? recordId;

  /// Server `updated_at` timestamp used for Realtime echo suppression.
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [table, groupId, recordId, updatedAt];
}
