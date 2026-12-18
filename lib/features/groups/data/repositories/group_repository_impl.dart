import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/database/daos/groups_dao.dart';
import 'package:smart_split/core/domain/currency_code.dart';
import 'package:smart_split/core/domain/failure.dart';
import 'package:smart_split/core/domain/result.dart';
import 'package:smart_split/features/groups/data/mappers/group_mapper.dart';
import 'package:smart_split/features/groups/domain/entities/group.dart';
import 'package:smart_split/features/groups/domain/entities/group_member.dart';
import 'package:smart_split/features/groups/domain/repositories/group_repository.dart';
import 'package:uuid/uuid.dart';

/// Offline-first Drift implementation of [GroupRepository].
final class GroupRepositoryImpl implements GroupRepository {
  /// Creates a [GroupRepositoryImpl].
  const new({required this._groupsDao, required this._uuid});

  final GroupsDao _groupsDao;
  final Uuid _uuid;

  static const List<String> _avatarPalette = [
    '#059669',
    '#0D9488',
    '#6366F1',
    '#D97706',
    '#E11D48',
    '#0284C7',
  ];

  @override
  Stream<List<Group>> watchGroups() {
    return Rx.combineLatest2<
      List<GroupsTableData>,
      List<GroupMembersTableData>,
      List<Group>
    >(_groupsDao.watchActiveGroups(), _groupsDao.watchAllActiveMembers(), (
      groups,
      members,
    ) {
      final membersByGroup = <String, List<GroupMembersTableData>>{};
      for (final member in members) {
        membersByGroup.putIfAbsent(member.groupId, () => []).add(member);
      }
      return groups
          .map(
            (g) =>
                GroupMapper.groupToDomain(g, membersByGroup[g.id] ?? const []),
          )
          .toList(growable: false);
    });
  }

  @override
  Stream<Group?> watchGroupById(String groupId) {
    return Rx.combineLatest2<
      GroupsTableData?,
      List<GroupMembersTableData>,
      Group?
    >(
      _groupsDao.watchGroupById(groupId),
      _groupsDao.watchGroupMembers(groupId),
      (group, members) =>
          group == null ? null : GroupMapper.groupToDomain(group, members),
    );
  }

  @override
  Future<Result<Group>> createGroup({
    required String name,
    required CurrencyCode currency,
    required String currentUserName,
    required List<String> otherMemberNames,
  }) async {
    try {
      final now = DateTime.now().toUtc();
      final groupId = _uuid.v4();
      final inviteCode = 'SPLIT-${_uuid.v4().substring(0, 4).toUpperCase()}';

      final groupCompanion = GroupsTableCompanion.insert(
        id: groupId,
        name: name,
        currencyCode: currency.code,
        inviteCode: inviteCode,
        createdAt: now,
        updatedAt: now,
      );

      final allNames = <String>[currentUserName, ...otherMemberNames];
      final memberCompanions = <GroupMembersTableCompanion>[];
      final outboxEntries = <SyncOutboxTableCompanion>[
        SyncOutboxTableCompanion.insert(
          id: _uuid.v4(),
          entityType: 'groups',
          entityId: groupId,
          operation: 'upsert',
          payloadJson: jsonEncode(
            GroupMapper.groupToOutboxPayload(
              id: groupId,
              name: name,
              currencyCode: currency.code,
              inviteCode: inviteCode,
              createdAt: now,
              updatedAt: now,
            ),
          ),
          idempotencyKey: _uuid.v4(),
          createdAt: now,
        ),
      ];

      final domainMembers = <GroupMember>[];
      for (var i = 0; i < allNames.length; i++) {
        final memberId = _uuid.v4();
        final colorHex = _avatarPalette[i % _avatarPalette.length];
        final isCurrent = i == 0;
        final memberName = allNames[i];

        memberCompanions.add(
          GroupMembersTableCompanion.insert(
            id: memberId,
            groupId: groupId,
            displayName: memberName,
            avatarColorHex: colorHex,
            isCurrentUser: Value(isCurrent),
            createdAt: now,
            updatedAt: now,
          ),
        );

        outboxEntries.add(
          SyncOutboxTableCompanion.insert(
            id: _uuid.v4(),
            entityType: 'group_members',
            entityId: memberId,
            operation: 'upsert',
            payloadJson: jsonEncode(
              GroupMapper.memberToOutboxPayload(
                id: memberId,
                groupId: groupId,
                displayName: memberName,
                avatarColorHex: colorHex,
                isCurrentUser: isCurrent,
                createdAt: now,
                updatedAt: now,
              ),
            ),
            idempotencyKey: _uuid.v4(),
            createdAt: now,
          ),
        );

        domainMembers.add(
          GroupMember(
            id: memberId,
            groupId: groupId,
            displayName: memberName,
            avatarColorHex: colorHex,
            isCurrentUser: isCurrent,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await _groupsDao.insertGroupWithMembersAndOutbox(
        group: groupCompanion,
        members: memberCompanions,
        outboxEntries: outboxEntries,
      );

      return Success(
        Group(
          id: groupId,
          name: name,
          currency: currency,
          inviteCode: inviteCode,
          members: domainMembers,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to create group: $error'));
    }
  }

  @override
  Future<Result<GroupMember>> addMember({
    required String groupId,
    required String displayName,
  }) async {
    try {
      final existingMembers = await _groupsDao.watchGroupMembers(groupId).first;
      final now = DateTime.now().toUtc();
      final memberId = _uuid.v4();
      final colorHex =
          _avatarPalette[existingMembers.length % _avatarPalette.length];

      await _groupsDao.insertMemberWithOutbox(
        member: GroupMembersTableCompanion.insert(
          id: memberId,
          groupId: groupId,
          displayName: displayName,
          avatarColorHex: colorHex,
          createdAt: now,
          updatedAt: now,
        ),
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: _uuid.v4(),
          entityType: 'group_members',
          entityId: memberId,
          operation: 'upsert',
          payloadJson: jsonEncode(
            GroupMapper.memberToOutboxPayload(
              id: memberId,
              groupId: groupId,
              displayName: displayName,
              avatarColorHex: colorHex,
              isCurrentUser: false,
              createdAt: now,
              updatedAt: now,
            ),
          ),
          idempotencyKey: _uuid.v4(),
          createdAt: now,
        ),
      );

      return Success(
        GroupMember(
          id: memberId,
          groupId: groupId,
          displayName: displayName,
          avatarColorHex: colorHex,
          isCurrentUser: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to add group member: $error'));
    }
  }

  @override
  Future<Result<void>> softDeleteGroup(String groupId) async {
    try {
      final deletedAt = DateTime.now().toUtc();
      await _groupsDao.softDeleteGroupWithOutbox(
        groupId: groupId,
        deletedAt: deletedAt,
        outboxEntry: SyncOutboxTableCompanion.insert(
          id: _uuid.v4(),
          entityType: 'groups',
          entityId: groupId,
          operation: 'delete',
          payloadJson: jsonEncode({
            'id': groupId,
            'deleted_at': deletedAt.toIso8601String(),
          }),
          idempotencyKey: _uuid.v4(),
          createdAt: deletedAt,
        ),
      );
      return const Success(null);
    } on Exception catch (error) {
      return Err(StorageFailure('Failed to delete group: $error'));
    }
  }
}
