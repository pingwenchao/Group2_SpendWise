import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../models/group_models.dart';
import '../../models/user_profile.dart';
import 'group_sync_backend.dart';

/// Cloud Firestore implementation of [GroupSyncBackend] (Spark Free-Tier safe).
///
/// Collections (paired with `docs/firestore.rules`):
/// - `user_directory/{emailLower}` (exact `get` only; no `list`)
/// - `groups/{groupId}`
/// - `groups/{groupId}/shared_expenses/{expenseId}`
/// - `group_invites/{inviteId}`
/// - `group_codes/{codeUpper}`
class FirestoreGroupSyncBackend implements GroupSyncBackend {
  static const Duration networkTimeout = Duration(seconds: 20);
  static const String _directoryCol = 'user_directory';
  static const String _groupsCol = 'groups';
  static const String _expensesSubcol = 'shared_expenses';
  static const String _invitesCol = 'group_invites';
  static const String _codesCol = 'group_codes';

  final FirebaseFirestore _firestore;
  final Uuid _uuid = const Uuid();

  FirestoreGroupSyncBackend({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  bool get isFirebaseBacked => true;

  @override
  Future<void> publishDirectoryUser(UserProfile user) async {
    final emailLower = user.email.trim().toLowerCase();
    if (emailLower.isEmpty) return;
    final entry = DirectoryUser(
      uid: user.uid,
      name: user.name,
      emailLower: emailLower,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _firestore
        .collection(_directoryCol)
        .doc(emailLower)
        .set(entry.toMap(), SetOptions(merge: true))
        .timeout(networkTimeout);
  }

  @override
  Future<DirectoryUser?> lookupUserByEmail(String email) async {
    final emailLower = email.trim().toLowerCase();
    if (emailLower.isEmpty) return null;
    final doc = await _firestore
        .collection(_directoryCol)
        .doc(emailLower)
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    if (!doc.exists || doc.data() == null) return null;
    return DirectoryUser.fromMap(doc.data()!);
  }

  Future<String> _allocateUniqueCode() async {
    for (int i = 0; i < 6; i++) {
      final candidate = generateGroupInviteCode();
      final doc = await _firestore
          .collection(_codesCol)
          .doc(candidate)
          .get(const GetOptions(source: Source.server))
          .timeout(networkTimeout);
      if (!doc.exists) return candidate;
    }
    return generateGroupInviteCode();
  }

  @override
  Future<SpendGroup> createGroup({
    required UserProfile owner,
    required String name,
    required GroupType type,
    required String currencyCode,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    final code = await _allocateUniqueCode();
    final group = SpendGroup(
      id: id,
      name: name.trim(),
      type: type,
      ownerUid: owner.uid,
      currencyCode: currencyCode,
      inviteCode: code,
      memberUids: [owner.uid],
      members: {
        owner.uid: GroupMember(
          uid: owner.uid,
          name: owner.name,
          email: owner.email,
          role: 'owner',
          joinedAt: now,
        ),
      },
      createdAt: now,
      updatedAt: now,
    );
    final preview = GroupCodePreview(
      groupId: id,
      groupName: group.name,
      groupType: group.type,
      ownerUid: owner.uid,
      ownerName: owner.name,
      inviteCode: code,
    );
    final batch = _firestore.batch();
    batch.set(_firestore.collection(_groupsCol).doc(id), group.toMap());
    batch.set(_firestore.collection(_codesCol).doc(code), preview.toMap());
    await batch.commit().timeout(networkTimeout);
    return group;
  }

  @override
  Future<String> regenerateInviteCode({required SpendGroup group}) async {
    final nextCode = await _allocateUniqueCode();
    final ownerName = group.members[group.ownerUid]?.name ?? 'Owner';
    final preview = GroupCodePreview(
      groupId: group.id,
      groupName: group.name,
      groupType: group.type,
      ownerUid: group.ownerUid,
      ownerName: ownerName,
      inviteCode: nextCode,
    );
    final batch = _firestore.batch();
    if (group.inviteCode.isNotEmpty) {
      batch.delete(
        _firestore.collection(_codesCol).doc(group.inviteCode.toUpperCase()),
      );
    }
    batch.set(_firestore.collection(_codesCol).doc(nextCode), preview.toMap());
    batch.set(
      _firestore.collection(_groupsCol).doc(group.id),
      {
        'inviteCode': nextCode,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      SetOptions(merge: true),
    );
    await batch.commit().timeout(networkTimeout);
    return nextCode;
  }

  @override
  Future<GroupCodePreview?> previewGroupByCode(String code) async {
    final norm = code.trim().toUpperCase();
    if (norm.isEmpty) return null;
    final doc = await _firestore
        .collection(_codesCol)
        .doc(norm)
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    if (!doc.exists || doc.data() == null) return null;
    return GroupCodePreview.fromMap(doc.data()!);
  }

  @override
  Future<SpendGroup?> joinGroupByCode({
    required UserProfile user,
    required String code,
  }) async {
    final preview = await previewGroupByCode(code);
    if (preview == null) return null;
    final now = DateTime.now().millisecondsSinceEpoch;
    final groupRef = _firestore.collection(_groupsCol).doc(preview.groupId);
    final member = GroupMember(
      uid: user.uid,
      name: user.name,
      email: user.email,
      role: 'member',
      joinedAt: now,
    );
    await groupRef.update({
      'memberUids': FieldValue.arrayUnion([user.uid]),
      'members.${user.uid}': member.toMap(),
      'updatedAt': now,
    }).timeout(networkTimeout);
    final updatedDoc = await groupRef
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    if (!updatedDoc.exists || updatedDoc.data() == null) return null;
    final data = Map<String, dynamic>.from(updatedDoc.data()!);
    data.putIfAbsent('id', () => updatedDoc.id);
    return SpendGroup.fromMap(data);
  }

  @override
  Future<GroupInvite> sendInvite({
    required SpendGroup group,
    required UserProfile fromUser,
    required DirectoryUser toUser,
  }) async {
    final id = _uuid.v4();
    final invite = GroupInvite(
      id: id,
      groupId: group.id,
      groupName: group.name,
      groupType: group.type,
      fromUid: fromUser.uid,
      fromName: fromUser.name,
      fromEmail: fromUser.email,
      toUid: toUser.uid,
      toEmail: toUser.emailLower,
      status: 'pending',
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _firestore
        .collection(_invitesCol)
        .doc(id)
        .set(invite.toMap())
        .timeout(networkTimeout);
    return invite;
  }

  @override
  Future<List<GroupInvite>> fetchIncomingInvites(String uid) async {
    final snap = await _firestore
        .collection(_invitesCol)
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    final list = <GroupInvite>[];
    for (final doc in snap.docs) {
      try {
        final data = Map<String, dynamic>.from(doc.data());
        data.putIfAbsent('id', () => doc.id);
        list.add(GroupInvite.fromMap(data));
      } catch (e) {
        debugPrint('Skipped malformed invite ${doc.id}: $e');
      }
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<SpendGroup?> respondToInvite({
    required GroupInvite invite,
    required UserProfile user,
    required bool accept,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final inviteRef = _firestore.collection(_invitesCol).doc(invite.id);
    if (!accept) {
      await inviteRef.update({
        'status': 'declined',
        'respondedAt': now,
      }).timeout(networkTimeout);
      return null;
    }

    final groupRef = _firestore.collection(_groupsCol).doc(invite.groupId);
    final member = GroupMember(
      uid: user.uid,
      name: user.name,
      email: user.email,
      role: 'member',
      joinedAt: now,
    );
    final batch = _firestore.batch();
    batch.update(inviteRef, {
      'status': 'accepted',
      'respondedAt': now,
    });
    batch.update(groupRef, {
      'memberUids': FieldValue.arrayUnion([user.uid]),
      'members.${user.uid}': member.toMap(),
      'updatedAt': now,
    });
    await batch.commit().timeout(networkTimeout);

    final updatedDoc = await groupRef
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    if (!updatedDoc.exists || updatedDoc.data() == null) return null;
    final data = Map<String, dynamic>.from(updatedDoc.data()!);
    data.putIfAbsent('id', () => updatedDoc.id);
    return SpendGroup.fromMap(data);
  }

  @override
  Future<void> leaveGroup({
    required String groupId,
    required String uid,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final groupRef = _firestore.collection(_groupsCol).doc(groupId);
    final snap = await groupRef
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    final data = snap.data();
    if (!snap.exists || data == null) return;

    final rawUids = data['memberUids'];
    final remaining = rawUids is List
        ? rawUids
            .map((e) => e.toString())
            .where((id) => id.isNotEmpty && id != uid)
            .toList()
        : <String>[];
    final inviteCode = (data['inviteCode'] ?? '').toString().trim().toUpperCase();

    if (remaining.isEmpty) {
      final batch = _firestore.batch();
      batch.update(groupRef, {
        'memberUids': FieldValue.arrayRemove([uid]),
        'members.$uid': FieldValue.delete(),
        'isDeleted': true,
        'updatedAt': now,
      });
      if (inviteCode.isNotEmpty) {
        batch.delete(_firestore.collection(_codesCol).doc(inviteCode));
      }
      await batch.commit().timeout(networkTimeout);
      return;
    }

    await groupRef.update({
      'memberUids': FieldValue.arrayRemove([uid]),
      'members.$uid': FieldValue.delete(),
      'updatedAt': now,
    }).timeout(networkTimeout);
  }

  @override
  Future<List<SpendGroup>> fetchGroupsForUser(String uid) async {
    final snap = await _firestore
        .collection(_groupsCol)
        .where('memberUids', arrayContains: uid)
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    final result = <SpendGroup>[];
    for (final doc in snap.docs) {
      try {
        final data = Map<String, dynamic>.from(doc.data());
        data.putIfAbsent('id', () => doc.id);
        final group = SpendGroup.fromMap(data);
        if (!group.isDeleted) result.add(group);
      } catch (e) {
        debugPrint('Skipped malformed group ${doc.id}: $e');
      }
    }
    result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return result;
  }

  @override
  Future<List<SharedExpense>> fetchGroupExpenses(String groupId) async {
    final snap = await _firestore
        .collection(_groupsCol)
        .doc(groupId)
        .collection(_expensesSubcol)
        .get(const GetOptions(source: Source.server))
        .timeout(networkTimeout);
    final result = <SharedExpense>[];
    for (final doc in snap.docs) {
      try {
        final data = Map<String, dynamic>.from(doc.data());
        data.putIfAbsent('id', () => doc.id);
        data.putIfAbsent('groupId', () => groupId);
        final exp = SharedExpense.fromMap(data);
        if (!exp.isDeleted) result.add(exp);
      } catch (e) {
        debugPrint('Skipped malformed shared expense ${doc.id}: $e');
      }
    }
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  @override
  Future<void> upsertSharedExpense(SharedExpense expense) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ref = _firestore
        .collection(_groupsCol)
        .doc(expense.groupId)
        .collection(_expensesSubcol)
        .doc(expense.id);
    await ref
        .set(expense.copyWith(updatedAt: now).toMap(), SetOptions(merge: true))
        .timeout(networkTimeout);
  }

  @override
  Future<void> markShareSettled({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required bool settled,
  }) async {
    final ref = _firestore
        .collection(_groupsCol)
        .doc(groupId)
        .collection(_expensesSubcol)
        .doc(expenseId);
    await ref.update({
      'shares.$memberUid.settled': settled,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }).timeout(networkTimeout);
  }

  @override
  Future<void> markShareSynced({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required String personalTxId,
  }) async {
    final ref = _firestore
        .collection(_groupsCol)
        .doc(groupId)
        .collection(_expensesSubcol)
        .doc(expenseId);
    await ref.update({
      'shares.$memberUid.syncedToPersonal': true,
      'shares.$memberUid.personalTxId': personalTxId,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }).timeout(networkTimeout);
  }

  @override
  Stream<List<SpendGroup>> watchGroupsForUser(String uid) {
    return _firestore
        .collection(_groupsCol)
        .where('memberUids', arrayContains: uid)
        .snapshots()
        .map((snap) {
      final result = <SpendGroup>[];
      for (final doc in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data.putIfAbsent('id', () => doc.id);
          final group = SpendGroup.fromMap(data);
          if (!group.isDeleted) result.add(group);
        } catch (e) {
          debugPrint('Skipped malformed group ${doc.id}: $e');
        }
      }
      result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return result;
    });
  }

  @override
  Stream<List<GroupInvite>> watchIncomingInvites(String uid) {
    return _firestore
        .collection(_invitesCol)
        .where('toUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snap) {
      final list = <GroupInvite>[];
      for (final doc in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data.putIfAbsent('id', () => doc.id);
          list.add(GroupInvite.fromMap(data));
        } catch (e) {
          debugPrint('Skipped malformed invite ${doc.id}: $e');
        }
      }
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  @override
  Stream<List<SharedExpense>> watchGroupExpenses(String groupId) {
    return _firestore
        .collection(_groupsCol)
        .doc(groupId)
        .collection(_expensesSubcol)
        .snapshots()
        .map((snap) {
      final result = <SharedExpense>[];
      for (final doc in snap.docs) {
        try {
          final data = Map<String, dynamic>.from(doc.data());
          data.putIfAbsent('id', () => doc.id);
          data.putIfAbsent('groupId', () => groupId);
          final exp = SharedExpense.fromMap(data);
          if (!exp.isDeleted) result.add(exp);
        } catch (e) {
          debugPrint('Skipped malformed shared expense ${doc.id}: $e');
        }
      }
      result.sort((a, b) => b.date.compareTo(a.date));
      return result;
    });
  }

  @override
  Future<SpendGroup> updateGroupDetails({
    required SpendGroup group,
    required String name,
    required String currencyCode,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final nextName = name.trim().isNotEmpty ? name.trim() : group.name;
    final nextBudget = clearMonthlyBudget ? null : monthlyBudget;
    final updated = group.copyWith(
      name: nextName,
      currencyCode: currencyCode,
      monthlyBudget: nextBudget,
      clearMonthlyBudget: clearMonthlyBudget,
      updatedAt: now,
    );
    await _firestore
        .collection(_groupsCol)
        .doc(group.id)
        .set(
          {
            'name': updated.name,
            'currencyCode': updated.currencyCode,
            'monthlyBudget': nextBudget,
            'updatedAt': now,
          },
          SetOptions(merge: true),
        )
        .timeout(networkTimeout);
    return updated;
  }

  @override
  Future<void> removeMember({
    required String groupId,
    required String targetUid,
  }) =>
      leaveGroup(groupId: groupId, uid: targetUid);

  @override
  Future<void> softDeleteSharedExpense({
    required String groupId,
    required String expenseId,
  }) async {
    await _firestore
        .collection(_groupsCol)
        .doc(groupId)
        .collection(_expensesSubcol)
        .doc(expenseId)
        .update({
      'isDeleted': true,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    }).timeout(networkTimeout);
  }
}
