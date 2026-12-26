import 'dart:async';
import 'dart:math';

import '../../models/group_models.dart';
import '../../models/user_profile.dart';

/// Preview metadata returned when validating a 6-character group invite code.
class GroupCodePreview {
  final String groupId;
  final String groupName;
  final GroupType groupType;
  final String ownerUid;
  final String ownerName;
  final String inviteCode;

  const GroupCodePreview({
    required this.groupId,
    required this.groupName,
    required this.groupType,
    this.ownerUid = '',
    required this.ownerName,
    required this.inviteCode,
  });

  Map<String, dynamic> toMap() => {
        'groupId': groupId,
        'groupName': groupName,
        'groupType': groupType.name,
        'ownerUid': ownerUid,
        'ownerName': ownerName,
        'inviteCode': inviteCode.toUpperCase(),
      };

  factory GroupCodePreview.fromMap(Map<String, dynamic> map) {
    return GroupCodePreview(
      groupId: (map['groupId'] ?? '').toString(),
      groupName: (map['groupName'] ?? '').toString(),
      groupType: GroupType.fromStorage(map['groupType']?.toString()),
      ownerUid: (map['ownerUid'] ?? '').toString(),
      ownerName: (map['ownerName'] ?? '').toString(),
      inviteCode: (map['inviteCode'] ?? '').toString().toUpperCase(),
    );
  }
}

/// Generates unambiguous 6-character uppercase invite codes.
String generateGroupInviteCode([Random? rng]) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = rng ?? Random.secure();
  return List.generate(6, (_) => alphabet[r.nextInt(alphabet.length)]).join();
}

/// Remote synchronization contract for Family Groups, email/code invites,
/// shared expenses, and settlement/sync flags.
abstract class GroupSyncBackend {
  bool get isFirebaseBacked;

  Future<void> publishDirectoryUser(UserProfile user);

  Future<DirectoryUser?> lookupUserByEmail(String email);

  Future<SpendGroup> createGroup({
    required UserProfile owner,
    required String name,
    required GroupType type,
    required String currencyCode,
  });

  Future<String> regenerateInviteCode({required SpendGroup group});

  Future<GroupCodePreview?> previewGroupByCode(String code);

  Future<SpendGroup?> joinGroupByCode({
    required UserProfile user,
    required String code,
  });

  Future<GroupInvite> sendInvite({
    required SpendGroup group,
    required UserProfile fromUser,
    required DirectoryUser toUser,
  });

  Future<List<GroupInvite>> fetchIncomingInvites(String uid);

  Future<SpendGroup?> respondToInvite({
    required GroupInvite invite,
    required UserProfile user,
    required bool accept,
  });

  Future<void> leaveGroup({
    required String groupId,
    required String uid,
  });

  Future<List<SpendGroup>> fetchGroupsForUser(String uid);

  Future<List<SharedExpense>> fetchGroupExpenses(String groupId);

  Future<void> upsertSharedExpense(SharedExpense expense);

  Future<void> markShareSettled({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required bool settled,
  });

  Future<void> markShareSynced({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required String personalTxId,
  });

  Stream<List<SpendGroup>> watchGroupsForUser(String uid);

  Stream<List<GroupInvite>> watchIncomingInvites(String uid);

  Stream<List<SharedExpense>> watchGroupExpenses(String groupId);

  Future<SpendGroup> updateGroupDetails({
    required SpendGroup group,
    required String name,
    required String currencyCode,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
  });

  Future<void> removeMember({
    required String groupId,
    required String targetUid,
  });

  Future<void> softDeleteSharedExpense({
    required String groupId,
    required String expenseId,
  });
}

/// In-memory multi-user backend for tests and offline local preview mode.
class FakeGroupSyncBackend implements GroupSyncBackend {
  final Map<String, DirectoryUser> directory = {};
  final Map<String, SpendGroup> groups = {};
  final Map<String, GroupCodePreview> codes = {};
  final Map<String, GroupInvite> invites = {};
  final Map<String, Map<String, SharedExpense>> expenses = {};

  int _seq = 1;
  final Random _rng = Random(42);
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _emitChange() {
    if (!_changes.isClosed) _changes.add(null);
  }

  FakeGroupSyncBackend({bool seedDemoDirectory = true}) {
    if (seedDemoDirectory) {
      final now = DateTime.now().millisecondsSinceEpoch;
      directory['aisyah@student.upm.edu.my'] = DirectoryUser(
        uid: 'demo_friend_aisyah',
        name: 'Aisyah Rahman',
        emailLower: 'aisyah@student.upm.edu.my',
        updatedAt: now,
      );
      directory['daniel@student.upm.edu.my'] = DirectoryUser(
        uid: 'demo_friend_daniel',
        name: 'Daniel Lim',
        emailLower: 'daniel@student.upm.edu.my',
        updatedAt: now,
      );
    }
  }

  @override
  bool get isFirebaseBacked => false;

  String _nextId(String prefix) => '${prefix}_${_seq++}';

  int _nowMs() => DateTime.now().millisecondsSinceEpoch;

  @override
  Future<void> publishDirectoryUser(UserProfile user) async {
    final emailLower = user.email.trim().toLowerCase();
    if (emailLower.isEmpty) return;
    directory[emailLower] = DirectoryUser(
      uid: user.uid,
      name: user.name,
      emailLower: emailLower,
      updatedAt: _nowMs(),
    );
  }

  @override
  Future<DirectoryUser?> lookupUserByEmail(String email) async {
    final key = email.trim().toLowerCase();
    if (key.isEmpty) return null;
    return directory[key];
  }

  @override
  Future<SpendGroup> createGroup({
    required UserProfile owner,
    required String name,
    required GroupType type,
    required String currencyCode,
  }) async {
    final now = _nowMs();
    final id = _nextId('grp');
    String code = generateGroupInviteCode(_rng);
    while (codes.containsKey(code)) {
      code = generateGroupInviteCode(_rng);
    }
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
    groups[id] = group;
    codes[code] = GroupCodePreview(
      groupId: id,
      groupName: group.name,
      groupType: group.type,
      ownerUid: owner.uid,
      ownerName: owner.name,
      inviteCode: code,
    );
    _emitChange();
    return group;
  }

  @override
  Future<String> regenerateInviteCode({required SpendGroup group}) async {
    final existing = groups[group.id];
    if (existing == null) {
      throw StateError('Group not found.');
    }
    codes.remove(existing.inviteCode.toUpperCase());
    String next = generateGroupInviteCode(_rng);
    while (codes.containsKey(next)) {
      next = generateGroupInviteCode(_rng);
    }
    final ownerName =
        existing.members[existing.ownerUid]?.name ?? 'Owner';
    groups[group.id] = existing.copyWith(inviteCode: next, updatedAt: _nowMs());
    codes[next] = GroupCodePreview(
      groupId: existing.id,
      groupName: existing.name,
      groupType: existing.type,
      ownerUid: existing.ownerUid,
      ownerName: ownerName,
      inviteCode: next,
    );
    _emitChange();
    return next;
  }

  @override
  Future<GroupCodePreview?> previewGroupByCode(String code) async {
    final norm = code.trim().toUpperCase();
    if (norm.isEmpty) return null;
    return codes[norm];
  }

  @override
  Future<SpendGroup?> joinGroupByCode({
    required UserProfile user,
    required String code,
  }) async {
    final preview = await previewGroupByCode(code);
    if (preview == null) return null;
    final group = groups[preview.groupId];
    if (group == null || group.isDeleted) return null;
    if (group.memberUids.contains(user.uid)) return group;

    final nextUids = [...group.memberUids, user.uid];
    final nextMembers = Map<String, GroupMember>.from(group.members)
      ..[user.uid] = GroupMember(
        uid: user.uid,
        name: user.name,
        email: user.email,
        role: 'member',
        joinedAt: _nowMs(),
      );
    final updated = group.copyWith(
      memberUids: nextUids,
      members: nextMembers,
      updatedAt: _nowMs(),
    );
    groups[group.id] = updated;
    _emitChange();
    return updated;
  }

  @override
  Future<GroupInvite> sendInvite({
    required SpendGroup group,
    required UserProfile fromUser,
    required DirectoryUser toUser,
  }) async {
    final invite = GroupInvite(
      id: _nextId('inv'),
      groupId: group.id,
      groupName: group.name,
      groupType: group.type,
      fromUid: fromUser.uid,
      fromName: fromUser.name,
      fromEmail: fromUser.email,
      toUid: toUser.uid,
      toEmail: toUser.emailLower,
      status: 'pending',
      createdAt: _nowMs(),
    );
    invites[invite.id] = invite;
    _emitChange();
    return invite;
  }

  @override
  Future<List<GroupInvite>> fetchIncomingInvites(String uid) async {
    final list = invites.values
        .where((i) => i.toUid == uid && i.status == 'pending')
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<SpendGroup?> respondToInvite({
    required GroupInvite invite,
    required UserProfile user,
    required bool accept,
  }) async {
    final current = invites[invite.id];
    if (current == null || current.toUid != user.uid) return null;
    final now = _nowMs();
    invites[invite.id] = current.copyWith(
      status: accept ? 'accepted' : 'declined',
      respondedAt: now,
    );
    if (!accept) return null;

    final group = groups[current.groupId];
    if (group == null || group.isDeleted) return null;
    if (group.memberUids.contains(user.uid)) return group;

    final nextUids = [...group.memberUids, user.uid];
    final nextMembers = Map<String, GroupMember>.from(group.members)
      ..[user.uid] = GroupMember(
        uid: user.uid,
        name: user.name,
        email: user.email,
        role: 'member',
        joinedAt: now,
      );
    final updated = group.copyWith(
      memberUids: nextUids,
      members: nextMembers,
      updatedAt: now,
    );
    groups[group.id] = updated;
    _emitChange();
    return updated;
  }

  @override
  Future<void> leaveGroup({
    required String groupId,
    required String uid,
  }) async {
    final group = groups[groupId];
    if (group == null) return;
    final nextUids = group.memberUids.where((id) => id != uid).toList();
    final nextMembers = Map<String, GroupMember>.from(group.members)
      ..remove(uid);
    groups[groupId] = group.copyWith(
      memberUids: nextUids,
      members: nextMembers,
      updatedAt: _nowMs(),
      isDeleted: nextUids.isEmpty,
    );
    if (nextUids.isEmpty) {
      codes.remove(group.inviteCode.toUpperCase());
    }
    _emitChange();
  }

  @override
  Future<List<SpendGroup>> fetchGroupsForUser(String uid) async {
    final list = groups.values
        .where((g) => !g.isDeleted && g.memberUids.contains(uid))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<List<SharedExpense>> fetchGroupExpenses(String groupId) async {
    final list = (expenses[groupId]?.values ?? const <SharedExpense>[])
        .where((e) => !e.isDeleted)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<void> upsertSharedExpense(SharedExpense expense) async {
    final now = _nowMs();
    expenses.putIfAbsent(expense.groupId, () => {})[expense.id] =
        expense.copyWith(updatedAt: now);
    final group = groups[expense.groupId];
    if (group != null) {
      groups[expense.groupId] = group.copyWith(updatedAt: now);
    }
    _emitChange();
  }

  @override
  Future<void> markShareSettled({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required bool settled,
  }) async {
    final exp = expenses[groupId]?[expenseId];
    if (exp == null) return;
    final share = exp.shares[memberUid];
    if (share == null) return;
    final nextShares = Map<String, SharedExpenseShare>.from(exp.shares)
      ..[memberUid] = share.copyWith(settled: settled);
    expenses[groupId]![expenseId] =
        exp.copyWith(shares: nextShares, updatedAt: _nowMs());
    _emitChange();
  }

  @override
  Future<void> markShareSynced({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required String personalTxId,
  }) async {
    final exp = expenses[groupId]?[expenseId];
    if (exp == null) return;
    final share = exp.shares[memberUid];
    if (share == null) return;
    final nextShares = Map<String, SharedExpenseShare>.from(exp.shares)
      ..[memberUid] = share.copyWith(
        syncedToPersonal: true,
        personalTxId: personalTxId,
      );
    expenses[groupId]![expenseId] =
        exp.copyWith(shares: nextShares, updatedAt: _nowMs());
    _emitChange();
  }

  @override
  Stream<List<SpendGroup>> watchGroupsForUser(String uid) async* {
    yield await fetchGroupsForUser(uid);
    await for (final _ in _changes.stream) {
      yield await fetchGroupsForUser(uid);
    }
  }

  @override
  Stream<List<GroupInvite>> watchIncomingInvites(String uid) async* {
    yield await fetchIncomingInvites(uid);
    await for (final _ in _changes.stream) {
      yield await fetchIncomingInvites(uid);
    }
  }

  @override
  Stream<List<SharedExpense>> watchGroupExpenses(String groupId) async* {
    yield await fetchGroupExpenses(groupId);
    await for (final _ in _changes.stream) {
      yield await fetchGroupExpenses(groupId);
    }
  }

  @override
  Future<SpendGroup> updateGroupDetails({
    required SpendGroup group,
    required String name,
    required String currencyCode,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
  }) async {
    final existing = groups[group.id] ?? group;
    final updated = existing.copyWith(
      name: name.trim().isNotEmpty ? name.trim() : existing.name,
      currencyCode: currencyCode,
      monthlyBudget: monthlyBudget,
      clearMonthlyBudget: clearMonthlyBudget,
      updatedAt: _nowMs(),
    );
    groups[group.id] = updated;
    final codeKey = updated.inviteCode.toUpperCase();
    if (codes.containsKey(codeKey)) {
      codes[codeKey] = GroupCodePreview(
        groupId: updated.id,
        groupName: updated.name,
        groupType: updated.type,
        ownerUid: updated.ownerUid,
        ownerName: updated.members[updated.ownerUid]?.name ?? 'Owner',
        inviteCode: updated.inviteCode,
      );
    }
    _emitChange();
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
    final exp = expenses[groupId]?[expenseId];
    if (exp == null) return;
    final now = _nowMs();
    expenses[groupId]![expenseId] = exp.copyWith(
      isDeleted: true,
      updatedAt: now,
    );
    final group = groups[groupId];
    if (group != null) {
      groups[groupId] = group.copyWith(updatedAt: now);
    }
    _emitChange();
  }
}
