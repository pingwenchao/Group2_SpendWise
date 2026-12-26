import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/local/group_cache_store.dart';
import '../data/remote/group_sync_backend.dart';
import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/group_models.dart';
import '../models/transaction_item.dart';
import '../models/user_profile.dart';
import '../services/quota_service.dart';
import 'finance_viewmodel.dart';
import 'settings_viewmodel.dart';

/// Error codes thrown/surfaced by [GroupViewModel] so UI can localize clearly.
class GroupActionException implements Exception {
  final String code;
  final int? limit;

  const GroupActionException(this.code, {this.limit});

  @override
  String toString() => code;
}

/// Manages Family/Roommate/Friend circles, email & 6-character code joining,
/// shared expenses, minimal debt-settlement transfers, and idempotent 1-tap /
/// auto synchronization into each member's personal SQLite + Firestore ledger.
class GroupViewModel extends ChangeNotifier {
  final GroupSyncBackend _backend;
  final GroupCacheStore _cache;
  final Uuid _uuid = const Uuid();

  UserProfile? _activeUser;
  List<SpendGroup> _groups = [];
  List<GroupInvite> _incomingInvites = [];
  final Map<String, List<SharedExpense>> _expensesByGroup = {};
  bool _isLoading = false;
  bool _isSyncingShares = false;
  String? _errorMessage;
  bool _isDisposed = false;
  StreamSubscription<List<SpendGroup>>? _groupsSub;
  StreamSubscription<List<GroupInvite>>? _invitesSub;
  final Map<String, StreamSubscription<List<SharedExpense>>> _expenseSubs = {};
  void Function(String groupId)? onExpensesStreamUpdated;

  GroupViewModel({
    required this._backend,
    required this._cache,
  });

  void _cancelStreams() {
    unawaited(_groupsSub?.cancel());
    _groupsSub = null;
    unawaited(_invitesSub?.cancel());
    _invitesSub = null;
    for (final sub in _expenseSubs.values) {
      unawaited(sub.cancel());
    }
    _expenseSubs.clear();
  }

  void _syncExpenseStreams(String uid, List<SpendGroup> activeGroups) {
    final activeIds = activeGroups.map((g) => g.id).toSet();
    final staleIds =
        _expenseSubs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in staleIds) {
      unawaited(_expenseSubs.remove(id)?.cancel());
      _expensesByGroup.remove(id);
    }
    for (final g in activeGroups) {
      if (_expenseSubs.containsKey(g.id)) continue;
      _expenseSubs[g.id] = _backend.watchGroupExpenses(g.id).listen(
        (exps) {
          if (_isDisposed || _activeUser?.uid != uid) return;
          _expensesByGroup[g.id] = exps;
          unawaited(_cache.saveGroupExpenses(uid, g.id, exps));
          _safeNotify();
          onExpensesStreamUpdated?.call(g.id);
        },
        onError: (Object e) {
          debugPrint('Expense stream error (${g.id}): $e');
        },
      );
    }
  }

  UserProfile? get activeUser => _activeUser;
  bool get isFirebaseBacked => _backend.isFirebaseBacked;
  List<SpendGroup> get groups => List.unmodifiable(_groups);
  List<GroupInvite> get incomingInvites => List.unmodifiable(_incomingInvites);
  bool get isLoading => _isLoading;
  bool get isSyncingShares => _isSyncingShares;
  String? get errorMessage => _errorMessage;

  List<SharedExpense> expensesForGroup(String groupId) =>
      List.unmodifiable(_expensesByGroup[groupId] ?? const []);

  int get pendingInviteCount =>
      _incomingInvites.where((i) => i.isPending).length;

  int pendingSyncCountForGroup(String groupId, String uid) {
    int count = 0;
    for (final exp in _expensesByGroup[groupId] ?? const <SharedExpense>[]) {
      if (exp.isDeleted || exp.isSettlement) continue;
      final share = exp.shares[uid];
      if (share != null && share.amount > 0 && !share.syncedToPersonal) {
        count++;
      }
    }
    return count;
  }

  int totalPendingSyncCount(String uid) {
    int total = 0;
    for (final g in _groups) {
      total += pendingSyncCountForGroup(g.id, uid);
    }
    return total;
  }

  int totalBadgeCount(String uid) =>
      pendingInviteCount + totalPendingSyncCount(uid);

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      _safeNotify();
    }
  }

  Future<void> bindUser(UserProfile? user) async {
    _cancelStreams();
    _activeUser = user;
    _errorMessage = null;
    if (user == null) {
      _groups = [];
      _incomingInvites = [];
      _expensesByGroup.clear();
      _isLoading = false;
      _safeNotify();
      return;
    }

    // Load offline SQLite cache immediately so groups render without waiting.
    final cachedGroups = await _cache.loadGroups(user.uid);
    if (_activeUser?.uid != user.uid) return;
    _groups = cachedGroups;
    _expensesByGroup.clear();
    for (final g in cachedGroups) {
      _expensesByGroup[g.id] = await _cache.loadGroupExpenses(user.uid, g.id);
    }
    _safeNotify();

    // Publish directory entry best-effort, then attach real-time streams.
    try {
      await _backend.publishDirectoryUser(user);
    } catch (e) {
      debugPrint('Group directory publish failed: $e');
    }
    if (_activeUser?.uid != user.uid || _isDisposed) return;

    _groupsSub = _backend.watchGroupsForUser(user.uid).listen(
      (fetchedGroups) {
        if (_isDisposed || _activeUser?.uid != user.uid) return;
        _groups = fetchedGroups;
        unawaited(_cache.saveGroups(user.uid, fetchedGroups));
        _syncExpenseStreams(user.uid, fetchedGroups);
        _safeNotify();
      },
      onError: (Object e) {
        debugPrint('Groups stream error: $e');
      },
    );
    _invitesSub = _backend.watchIncomingInvites(user.uid).listen(
      (fetchedInvites) {
        if (_isDisposed || _activeUser?.uid != user.uid) return;
        _incomingInvites = fetchedInvites;
        _safeNotify();
      },
      onError: (Object e) {
        debugPrint('Invites stream error: $e');
      },
    );

    await refresh();
  }

  Future<void> refresh() async {
    final user = _activeUser;
    if (user == null) return;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();
    try {
      final fetchedGroups = await _backend.fetchGroupsForUser(user.uid);
      final fetchedInvites = await _backend.fetchIncomingInvites(user.uid);
      if (_activeUser?.uid != user.uid) return;

      _groups = fetchedGroups;
      _incomingInvites = fetchedInvites;
      await _cache.saveGroups(user.uid, fetchedGroups);

      for (final g in fetchedGroups) {
        final exps = await _backend.fetchGroupExpenses(g.id);
        if (_activeUser?.uid != user.uid) return;
        _expensesByGroup[g.id] = exps;
        await _cache.saveGroupExpenses(user.uid, g.id, exps);
      }
    } catch (e) {
      debugPrint('Group refresh failed: $e');
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<DirectoryUser?> lookupRegisteredFriend(String email) async {
    final trimmed = email.trim().toLowerCase();
    if (trimmed.isEmpty) return null;
    return _backend.lookupUserByEmail(trimmed);
  }

  /// Refreshes the user's `user_directory/{emailLower}` entry after a display
  /// name update so friends immediately see the updated name on lookup.
  Future<void> syncDirectoryProfile(UserProfile user) async {
    try {
      await _backend.publishDirectoryUser(user);
    } catch (e) {
      debugPrint('Group directory sync failed: $e');
    }
  }

  Future<SpendGroup> createGroup({
    required UserProfile user,
    required String name,
    required GroupType type,
    required String currencyCode,
  }) async {
    final limits = QuotaService.limitsFor(user.planTier);
    if (!limits.canJoinOrCreateGroup(_groups.length)) {
      throw GroupActionException(
        'GROUP_LIMIT_REACHED',
        limit: limits.maxGroups,
      );
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const GroupActionException('GROUP_NAME_EMPTY');
    }
    final group = await _backend.createGroup(
      owner: user,
      name: trimmed,
      type: type,
      currencyCode: CurrencyCatalog.normalizeCode(currencyCode),
    );
    _groups = [group, ..._groups.where((g) => g.id != group.id)];
    _expensesByGroup.putIfAbsent(group.id, () => []);
    await _cache.saveGroups(user.uid, _groups);
    _safeNotify();
    return group;
  }

  Future<String> regenerateInviteCode(SpendGroup group) async {
    final nextCode = await _backend.regenerateInviteCode(group: group);
    _groups = [
      for (final g in _groups)
        g.id == group.id ? g.copyWith(inviteCode: nextCode) : g,
    ];
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroups(uid, _groups);
    _safeNotify();
    return nextCode;
  }

  Future<GroupCodePreview?> previewGroupByCode(String code) async {
    final norm = code.trim().toUpperCase();
    if (norm.length < 4) return null;
    return _backend.previewGroupByCode(norm);
  }

  Future<SpendGroup?> joinGroupByCode({
    required UserProfile user,
    required String code,
  }) async {
    final limits = QuotaService.limitsFor(user.planTier);
    final preview = await previewGroupByCode(code);
    if (preview == null) return null;

    if (!_groups.any((g) => g.id == preview.groupId) &&
        !limits.canJoinOrCreateGroup(_groups.length)) {
      throw GroupActionException(
        'GROUP_LIMIT_REACHED',
        limit: limits.maxGroups,
      );
    }

    final joined = await _backend.joinGroupByCode(user: user, code: code);
    if (joined != null) {
      _groups = [joined, ..._groups.where((g) => g.id != joined.id)];
      final exps = await _backend.fetchGroupExpenses(joined.id);
      _expensesByGroup[joined.id] = exps;
      await _cache.saveGroups(user.uid, _groups);
      await _cache.saveGroupExpenses(user.uid, joined.id, exps);
      _safeNotify();
    }
    return joined;
  }

  Future<GroupInvite> inviteFriendByEmail({
    required SpendGroup group,
    required UserProfile fromUser,
    required DirectoryUser toUser,
  }) async {
    final limits = QuotaService.limitsFor(fromUser.planTier);
    if (group.members.length >= limits.maxMembersPerGroup) {
      throw GroupActionException(
        'MEMBER_LIMIT_REACHED',
        limit: limits.maxMembersPerGroup,
      );
    }
    if (group.memberUids.contains(toUser.uid)) {
      throw const GroupActionException('ALREADY_MEMBER');
    }
    return _backend.sendInvite(
      group: group,
      fromUser: fromUser,
      toUser: toUser,
    );
  }

  Future<SpendGroup?> respondToInvite({
    required GroupInvite invite,
    required UserProfile user,
    required bool accept,
  }) async {
    if (accept) {
      final limits = QuotaService.limitsFor(user.planTier);
      if (!_groups.any((g) => g.id == invite.groupId) &&
          !limits.canJoinOrCreateGroup(_groups.length)) {
        throw GroupActionException(
          'GROUP_LIMIT_REACHED',
          limit: limits.maxGroups,
        );
      }
    }

    final joined = await _backend.respondToInvite(
      invite: invite,
      user: user,
      accept: accept,
    );
    _incomingInvites = _incomingInvites.where((i) => i.id != invite.id).toList();
    if (joined != null) {
      _groups = [joined, ..._groups.where((g) => g.id != joined.id)];
      final exps = await _backend.fetchGroupExpenses(joined.id);
      _expensesByGroup[joined.id] = exps;
      await _cache.saveGroups(user.uid, _groups);
      await _cache.saveGroupExpenses(user.uid, joined.id, exps);
    }
    _safeNotify();
    return joined;
  }

  Future<void> leaveGroup({
    required String groupId,
    required String uid,
  }) async {
    await _backend.leaveGroup(groupId: groupId, uid: uid);
    _groups = _groups.where((g) => g.id != groupId).toList();
    _expensesByGroup.remove(groupId);
    await _cache.saveGroups(uid, _groups);
    _safeNotify();
  }

  Future<SharedExpense> addSharedExpense({
    required SpendGroup group,
    required UserProfile paidBy,
    required String title,
    required double totalAmount,
    required String currencyCode,
    required Map<String, double> shareAmountsByUid,
    bool includeSc10 = false,
    bool includeSst6 = false,
    String splitMode = 'equal',
    String categoryKey = 'food',
    String note = '',
    DateTime? date,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final expId = _uuid.v4();
    final normCurrency = CurrencyCatalog.normalizeCode(currencyCode);
    final shares = <String, SharedExpenseShare>{};
    for (final entry in shareAmountsByUid.entries) {
      final member = group.members[entry.key];
      final safeAmt = (entry.value * 100).round() / 100.0;
      if (safeAmt <= 0) continue;
      shares[entry.key] = SharedExpenseShare(
        uid: entry.key,
        name: member?.name ??
            (entry.key == paidBy.uid ? paidBy.name : entry.key),
        amount: safeAmt,
        settled: entry.key == paidBy.uid,
        syncedToPersonal: false,
      );
    }

    final expense = SharedExpense(
      id: expId,
      groupId: group.id,
      title: title.trim().isNotEmpty ? title.trim() : group.name,
      paidByUid: paidBy.uid,
      paidByName: paidBy.name,
      totalAmount: (totalAmount * 100).round() / 100.0,
      currencyCode: normCurrency,
      includeSc10: includeSc10,
      includeSst6: includeSst6,
      splitMode: splitMode,
      categoryKey: categoryKey,
      note: note.trim(),
      date: date ?? DateTime.now(),
      shares: shares,
      createdAt: now,
      updatedAt: now,
    );

    await _backend.upsertSharedExpense(expense);
    final nextList = [
      expense,
      ...(_expensesByGroup[group.id] ?? const <SharedExpense>[])
          .where((e) => e.id != expense.id),
    ];
    _expensesByGroup[group.id] = nextList;
    await _cache.saveGroupExpenses(paidBy.uid, group.id, nextList);
    _safeNotify();
    return expense;
  }

  Future<void> toggleShareSettled({
    required String groupId,
    required String expenseId,
    required String memberUid,
    required bool settled,
  }) async {
    await _backend.markShareSettled(
      groupId: groupId,
      expenseId: expenseId,
      memberUid: memberUid,
      settled: settled,
    );
    final current = _expensesByGroup[groupId] ?? const <SharedExpense>[];
    final next = [
      for (final e in current)
        if (e.id == expenseId && e.shares.containsKey(memberUid))
          e.copyWith(
            shares: Map<String, SharedExpenseShare>.from(e.shares)
              ..[memberUid] = e.shares[memberUid]!.copyWith(settled: settled),
          )
        else
          e,
    ];
    _expensesByGroup[groupId] = next;
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroupExpenses(uid, groupId, next);
    _safeNotify();
  }

  /// Idempotently writes every unsynced share belonging to [user] in [groupId]
  /// into [financeVm] using deterministic ID `split_<expenseId>_<uid>`.
  Future<int> syncPendingSharesForGroup({
    required String groupId,
    required UserProfile user,
    required FinanceViewModel financeVm,
    required SettingsViewModel settingsVm,
  }) async {
    if (_isSyncingShares) return 0;
    _isSyncingShares = true;
    _safeNotify();
    int syncedCount = 0;

    try {
      final list = List<SharedExpense>.from(
        _expensesByGroup[groupId] ?? const <SharedExpense>[],
      );
      final targetCurrency =
          CurrencyCatalog.normalizeCode(settingsVm.currencyCode);
      final updatedList = <SharedExpense>[];

      for (final exp in list) {
        final share = exp.shares[user.uid];
        if (exp.isDeleted ||
            exp.isSettlement ||
            share == null ||
            share.amount <= 0 ||
            share.syncedToPersonal) {
          updatedList.add(exp);
          continue;
        }

        final txId = exp.personalTxIdFor(user.uid);
        final alreadyExists = financeVm.transactions.any((t) => t.id == txId);

        if (!alreadyExists) {
          final srcCurrency = CurrencyCatalog.normalizeCode(exp.currencyCode);
          final isForeign = srcCurrency != targetCurrency;
          final convertedAmount = isForeign
              ? settingsVm.exchangeRateService.convert(
                  share.amount,
                  from: srcCurrency,
                  to: targetCurrency,
                )
              : share.amount;
          final safeAmount =
              convertedAmount > 0 ? convertedAmount : share.amount;
          final categoryId =
              CategoryItem.defaultIdFor(user.uid, exp.categoryKey);
          final resolvedNote = exp.note.trim().isNotEmpty
              ? '${exp.title} · ${exp.note.trim()}'
              : exp.title;

          await financeVm.saveTransaction(
            id: txId,
            type: TransactionType.expense,
            amount: safeAmount,
            categoryId: categoryId,
            date: exp.date,
            note: resolvedNote,
            originalAmount: isForeign ? share.amount : null,
            originalCurrency: isForeign ? srcCurrency : null,
          );
          syncedCount++;
        }

        await _backend.markShareSynced(
          groupId: groupId,
          expenseId: exp.id,
          memberUid: user.uid,
          personalTxId: txId,
        );

        final nextShares = Map<String, SharedExpenseShare>.from(exp.shares)
          ..[user.uid] = share.copyWith(
            syncedToPersonal: true,
            personalTxId: txId,
          );
        updatedList.add(exp.copyWith(shares: nextShares));
      }

      _expensesByGroup[groupId] = updatedList;
      await _cache.saveGroupExpenses(user.uid, groupId, updatedList);
    } finally {
      _isSyncingShares = false;
      _safeNotify();
    }

    return syncedCount;
  }

  /// Syncs unsynced shares across all joined groups (used for auto-sync).
  Future<int> syncAllPendingShares({
    required UserProfile user,
    required FinanceViewModel financeVm,
    required SettingsViewModel settingsVm,
  }) async {
    int total = 0;
    for (final g in List<SpendGroup>.from(_groups)) {
      if (pendingSyncCountForGroup(g.id, user.uid) == 0) continue;
      total += await syncPendingSharesForGroup(
        groupId: g.id,
        user: user,
        financeVm: financeVm,
        settingsVm: settingsVm,
      );
    }
    return total;
  }

  Future<SpendGroup> updateGroupDetails({
    required SpendGroup group,
    required String name,
    required String currencyCode,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
  }) async {
    final updated = await _backend.updateGroupDetails(
      group: group,
      name: name,
      currencyCode: currencyCode,
      monthlyBudget: monthlyBudget,
      clearMonthlyBudget: clearMonthlyBudget,
    );
    _groups = [
      for (final g in _groups) g.id == updated.id ? updated : g,
    ];
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroups(uid, _groups);
    _safeNotify();
    return updated;
  }

  Future<void> removeMember({
    required String groupId,
    required String targetUid,
  }) async {
    await _backend.removeMember(groupId: groupId, targetUid: targetUid);
    _groups = [
      for (final g in _groups)
        if (g.id == groupId)
          g.copyWith(
            memberUids: g.memberUids.where((id) => id != targetUid).toList(),
            members: Map<String, GroupMember>.from(g.members)
              ..remove(targetUid),
          )
        else
          g,
    ];
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroups(uid, _groups);
    _safeNotify();
  }

  Future<SharedExpense> editSharedExpense({
    required SharedExpense existing,
    required SpendGroup group,
    required String title,
    required double totalAmount,
    required Map<String, double> shareAmountsByUid,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final shares = <String, SharedExpenseShare>{};
    for (final entry in shareAmountsByUid.entries) {
      final safeAmt = (entry.value * 100).round() / 100.0;
      if (safeAmt <= 0) continue;
      final prev = existing.shares[entry.key];
      final member = group.members[entry.key];
      shares[entry.key] = SharedExpenseShare(
        uid: entry.key,
        name: member?.name ?? prev?.name ?? entry.key,
        amount: safeAmt,
        settled: prev?.settled ?? (entry.key == existing.paidByUid),
        syncedToPersonal: prev?.syncedToPersonal ?? false,
        personalTxId: prev?.personalTxId,
      );
    }
    final updated = existing.copyWith(
      title: title.trim().isNotEmpty ? title.trim() : existing.title,
      totalAmount: (totalAmount * 100).round() / 100.0,
      shares: shares,
      updatedAt: now,
    );
    await _backend.upsertSharedExpense(updated);
    final nextList = [
      for (final e in _expensesByGroup[group.id] ?? const <SharedExpense>[])
        e.id == updated.id ? updated : e,
    ];
    _expensesByGroup[group.id] = nextList;
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroupExpenses(uid, group.id, nextList);
    _safeNotify();
    return updated;
  }

  Future<void> deleteSharedExpense({
    required String groupId,
    required String expenseId,
  }) async {
    await _backend.softDeleteSharedExpense(
      groupId: groupId,
      expenseId: expenseId,
    );
    final nextList = (_expensesByGroup[groupId] ?? const <SharedExpense>[])
        .where((e) => e.id != expenseId)
        .toList();
    _expensesByGroup[groupId] = nextList;
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroupExpenses(uid, groupId, nextList);
    _safeNotify();
  }

  /// Records a settlement transfer (`fromUid -> toUid`) that zeros out the
  /// corresponding debt without creating personal expense entries.
  Future<SharedExpense> settleTransfer({
    required SpendGroup group,
    required SettlementTransfer transfer,
    required String label,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final exp = SharedExpense(
      id: _uuid.v4(),
      groupId: group.id,
      title: label,
      paidByUid: transfer.fromUid,
      paidByName: transfer.fromName,
      totalAmount: (transfer.amount * 100).round() / 100.0,
      currencyCode: group.currencyCode,
      categoryKey: 'bills',
      date: DateTime.now(),
      isSettlement: true,
      shares: {
        transfer.toUid: SharedExpenseShare(
          uid: transfer.toUid,
          name: transfer.toName,
          amount: (transfer.amount * 100).round() / 100.0,
          settled: false,
          syncedToPersonal: true,
        ),
      },
      createdAt: now,
      updatedAt: now,
    );
    await _backend.upsertSharedExpense(exp);
    final nextList = [
      exp,
      ...(_expensesByGroup[group.id] ?? const <SharedExpense>[])
          .where((e) => e.id != exp.id),
    ];
    _expensesByGroup[group.id] = nextList;
    final uid = _activeUser?.uid;
    if (uid != null) await _cache.saveGroupExpenses(uid, group.id, nextList);
    _safeNotify();
    return exp;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cancelStreams();
    super.dispose();
  }
}
