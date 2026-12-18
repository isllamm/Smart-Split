import 'dart:async';

import 'package:smart_split/features/sync/data/dtos/remote_delta_bundle.dart';
import 'package:smart_split/features/sync/domain/entities/realtime_change_signal.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Remote datasource contract decoupling `SyncRepositoryImpl` from Supabase.
abstract interface class RemoteSyncDataSource {
  /// Whether a live remote backend is available.
  bool get isConfigured;

  /// Whether the remote backend currently has an authenticated user session.
  bool get hasAuthenticatedSession;

  /// Upserts an entity payload idempotently (`onConflict: 'id'`).
  Future<void> upsertEntity({
    required String entityType,
    required Map<String, Object?> payload,
  });

  /// Propagates a soft-delete mutation to the remote entity table.
  Future<void> softDeleteEntity({
    required String entityType,
    required String entityId,
    required DateTime deletedAt,
  });

  /// Fetches all accessible rows updated strictly after [since].
  Future<RemoteDeltaBundle> fetchDeltas({required DateTime? since});

  /// Streams Realtime Postgres changes for active [groupIds].
  Stream<RealtimeChangeSignal> watchRealtimeChanges(List<String> groupIds);

  /// Calls the `join_group_by_invite_code` RPC and returns the joined group ID.
  Future<String> joinGroupByInviteCode({
    required String inviteCode,
    String? displayName,
  });
}

/// Supabase PostgREST + Realtime implementation of [RemoteSyncDataSource].
class SupabaseSyncDataSource implements RemoteSyncDataSource {
  /// Creates a [SupabaseSyncDataSource].
  const new(this._supabaseClient);

  final SupabaseClient? _supabaseClient;

  @override
  bool get isConfigured => _supabaseClient != null;

  @override
  bool get hasAuthenticatedSession =>
      _supabaseClient?.auth.currentSession != null;

  @override
  Future<void> upsertEntity({
    required String entityType,
    required Map<String, Object?> payload,
  }) async {
    final client = _requireClient();

    if (entityType == 'expenses') {
      final expenseRow = Map<String, Object?>.from(payload)
        ..remove('splits')
        ..remove('items');
      await client.from('expenses').upsert(expenseRow, onConflict: 'id');

      final rawSplits = payload['splits'];
      if (rawSplits is List) {
        final expenseId = payload['id'];
        final updatedAt = payload['updated_at'];
        final splitRows = [
          for (final item in rawSplits)
            if (item is Map<String, dynamic>)
              {
                'id': item['id'],
                'expense_id': expenseId,
                'member_id': item['member_id'],
                'owed_minor_units': item['owed_minor_units'],
                'updated_at': item['updated_at'] ?? updatedAt,
              },
        ];
        if (splitRows.isNotEmpty) {
          await client
              .from('expense_splits')
              .upsert(splitRows, onConflict: 'id');
        }
      }

      final rawItems = payload['items'];
      if (rawItems is List) {
        final expenseId = payload['id'];
        final updatedAt = payload['updated_at'];
        final itemRows = [
          for (final item in rawItems)
            if (item is Map<String, dynamic>)
              {
                'id': item['id'],
                'expense_id': expenseId,
                'name': item['name'],
                'quantity': item['quantity'] ?? 1,
                'unit_price_minor_units': item['unit_price_minor_units'],
                'total_price_minor_units': item['total_price_minor_units'],
                'assigned_member_ids_json':
                    item['assigned_member_ids_json'] ?? const <String>[],
                'updated_at': item['updated_at'] ?? updatedAt,
              },
        ];
        if (itemRows.isNotEmpty) {
          await client.from('expense_items').upsert(itemRows, onConflict: 'id');
        }
      }
      return;
    }

    await client.from(entityType).upsert(payload, onConflict: 'id');
  }

  @override
  Future<void> softDeleteEntity({
    required String entityType,
    required String entityId,
    required DateTime deletedAt,
  }) async {
    final client = _requireClient();
    final iso = deletedAt.toUtc().toIso8601String();
    await client
        .from(entityType)
        .update({'deleted_at': iso, 'updated_at': iso})
        .eq('id', entityId);

    if (entityType == 'expenses') {
      await client
          .from('expense_splits')
          .update({'deleted_at': iso, 'updated_at': iso})
          .eq('expense_id', entityId);
      await client
          .from('expense_items')
          .update({'deleted_at': iso, 'updated_at': iso})
          .eq('expense_id', entityId);
    }
  }

  @override
  Future<RemoteDeltaBundle> fetchDeltas({required DateTime? since}) async {
    final client = _requireClient();
    final sinceIso = since?.toUtc().toIso8601String();

    final groups = await _queryDelta(client, 'groups', sinceIso);
    final members = await _queryDelta(client, 'group_members', sinceIso);
    final expenses = await _queryDelta(client, 'expenses', sinceIso);
    final settlements = await _queryDelta(client, 'settlements', sinceIso);

    final expenseIds = [
      for (final row in expenses)
        if (row['id'] is String) row['id']! as String,
    ];

    final splits = expenseIds.isEmpty
        ? const <Map<String, Object?>>[]
        : _castRows(
            await client
                .from('expense_splits')
                .select()
                .inFilter('expense_id', expenseIds),
          );
    final items = expenseIds.isEmpty
        ? const <Map<String, Object?>>[]
        : _castRows(
            await client
                .from('expense_items')
                .select()
                .inFilter('expense_id', expenseIds),
          );

    return RemoteDeltaBundle(
      groups: groups,
      groupMembers: members,
      expenses: expenses,
      expenseSplits: splits,
      expenseItems: items,
      settlements: settlements,
    );
  }

  @override
  Stream<RealtimeChangeSignal> watchRealtimeChanges(List<String> groupIds) {
    final client = _supabaseClient;
    if (client == null || groupIds.isEmpty) {
      return const Stream<RealtimeChangeSignal>.empty();
    }

    late final StreamController<RealtimeChangeSignal> controller;
    final channels = <RealtimeChannel>[];

    controller = StreamController<RealtimeChangeSignal>.broadcast(
      onListen: () {
        for (final groupId in groupIds) {
          final channel = client
              .channel('smart_split_sync_$groupId')
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'expenses',
                filter: PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'group_id',
                  value: groupId,
                ),
                callback: (payload) =>
                    _emitSignal(controller, 'expenses', groupId, payload),
              )
              .onPostgresChanges(
                event: PostgresChangeEvent.all,
                schema: 'public',
                table: 'settlements',
                filter: PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: 'group_id',
                  value: groupId,
                ),
                callback: (payload) =>
                    _emitSignal(controller, 'settlements', groupId, payload),
              )
              .subscribe();
          channels.add(channel);
        }
      },
      onCancel: () async {
        for (final channel in channels) {
          await client.removeChannel(channel);
        }
        channels.clear();
      },
    );

    return controller.stream;
  }

  @override
  Future<String> joinGroupByInviteCode({
    required String inviteCode,
    String? displayName,
  }) async {
    final client = _requireClient();
    final result = await client.rpc<Object?>(
      'join_group_by_invite_code',
      params: {
        'p_invite_code': inviteCode.trim().toUpperCase(),
        'p_display_name': displayName,
      },
    );
    if (result is String && result.isNotEmpty) {
      return result;
    }
    throw const FormatException(
      'Invalid response from join_group_by_invite_code RPC.',
    );
  }

  static void _emitSignal(
    StreamController<RealtimeChangeSignal> controller,
    String table,
    String groupId,
    PostgresChangePayload payload,
  ) {
    if (controller.isClosed) {
      return;
    }
    final record = payload.newRecord.isNotEmpty
        ? payload.newRecord
        : payload.oldRecord;
    final rawId = record['id'];
    final rawUpdated = record['updated_at'];
    controller.add(
      RealtimeChangeSignal(
        table: table,
        groupId: groupId,
        recordId: rawId is String ? rawId : null,
        updatedAt: rawUpdated is String
            ? DateTime.tryParse(rawUpdated)?.toUtc()
            : null,
      ),
    );
  }

  Future<List<Map<String, Object?>>> _queryDelta(
    SupabaseClient client,
    String table,
    String? sinceIso,
  ) async {
    final query = client.from(table).select();
    final rows = sinceIso == null
        ? await query
        : await query.gt('updated_at', sinceIso);
    return _castRows(rows);
  }

  static List<Map<String, Object?>> _castRows(List<dynamic> rows) {
    return [
      for (final row in rows)
        if (row is Map<String, dynamic>) Map<String, Object?>.from(row),
    ];
  }

  SupabaseClient _requireClient() {
    final client = _supabaseClient;
    if (client == null) {
      throw StateError('Supabase is not configured.');
    }
    return client;
  }
}
