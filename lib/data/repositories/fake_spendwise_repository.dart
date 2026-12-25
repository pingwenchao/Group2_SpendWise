import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/recurring_rule.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import 'spendwise_repository.dart';

/// Deterministic in-memory [SpendWiseRepository] mirroring
/// [SqliteSpendWiseRepository] semantics for unit tests, widget tests,
/// and parallel frontend development.
class FakeSpendWiseRepository implements SpendWiseRepository {
  final Map<String, UserProfile> _profiles = {};
  final Map<String, CategoryItem> _categories = {};
  final Map<String, TransactionItem> _transactions = {};
  final Map<String, BudgetItem> _budgets = {};
  final Map<String, SavingsGoal> _goals = {};
  final Map<String, RecurringRule> _recurringRules = {};

  final Set<String> _dirtyCategories = {};
  final Set<String> _dirtyTransactions = {};
  final Set<String> _dirtyBudgets = {};
  final Set<String> _dirtyGoals = {};
  final Set<String> _dirtyRecurringRules = {};

  int _clock = 1000;

  int nextTimestamp() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _clock = now > _clock ? now : _clock + 1;
    return _clock;
  }

  @override
  Future<UserProfile?> getUserProfile(String uid) async => _profiles[uid];

  @override
  Future<void> upsertUserProfile(UserProfile profile) async {
    _profiles[profile.uid] = profile;
    if (profile.updatedAt > _clock) {
      _clock = profile.updatedAt;
    }
  }

  @override
  Future<void> seedDefaultCategories(String uid) async {
    final hasAny = _categories.values.any((c) => c.uid == uid && !c.isCustom);
    if (hasAny) return;
    final ts = nextTimestamp();
    for (final cat in CategoryItem.defaultCategoriesForUser(uid, updatedAt: ts)) {
      if (!_categories.containsKey(cat.id)) {
        _categories[cat.id] = cat;
        _dirtyCategories.add(cat.id);
      }
    }
  }

  @override
  Future<List<CategoryItem>> getCategories(String uid) async {
    final list = _categories.values
        .where((c) => c.uid == uid && !c.isDeleted)
        .toList()
      ..sort((a, b) {
        if (a.isCustom != b.isCustom) return a.isCustom ? 1 : -1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return list;
  }

  @override
  Future<void> upsertCategory(CategoryItem category) async {
    _categories[category.id] = category.copyWith(updatedAt: nextTimestamp());
    _dirtyCategories.add(category.id);
  }

  @override
  Future<void> deleteCustomCategory({
    required String uid,
    required String categoryId,
  }) async {
    final existing = _categories[categoryId];
    if (existing == null || existing.uid != uid || !existing.isCustom) return;

    await seedDefaultCategories(uid);
    final otherId = CategoryItem.otherCategoryIdFor(uid);
    final ts = nextTimestamp();

    _categories[categoryId] = existing.copyWith(isDeleted: true, updatedAt: ts);
    _dirtyCategories.add(categoryId);

    for (final entry in _transactions.entries.toList()) {
      final tx = entry.value;
      if (tx.uid == uid && !tx.isDeleted && tx.categoryId == categoryId) {
        _transactions[entry.key] =
            tx.copyWith(categoryId: otherId, updatedAt: ts);
        _dirtyTransactions.add(entry.key);
      }
    }

    for (final entry in _budgets.entries.toList()) {
      final b = entry.value;
      if (b.uid == uid && !b.isDeleted && b.categoryId == categoryId) {
        _budgets[entry.key] = b.copyWith(isDeleted: true, updatedAt: ts);
        _dirtyBudgets.add(entry.key);
      }
    }

    for (final entry in _recurringRules.entries.toList()) {
      final r = entry.value;
      if (r.uid == uid && !r.isDeleted && r.categoryId == categoryId) {
        _recurringRules[entry.key] =
            r.copyWith(categoryId: otherId, updatedAt: ts);
        _dirtyRecurringRules.add(entry.key);
      }
    }
  }

  @override
  Future<List<TransactionItem>> getTransactions(String uid) async {
    final list = _transactions.values
        .where((t) => t.uid == uid && !t.isDeleted)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<void> upsertTransaction(TransactionItem transaction) async {
    _transactions[transaction.id] =
        transaction.copyWith(updatedAt: nextTimestamp());
    _dirtyTransactions.add(transaction.id);
  }

  @override
  Future<void> deleteTransaction({
    required String uid,
    required String transactionId,
  }) async {
    final existing = _transactions[transactionId];
    if (existing == null || existing.uid != uid) return;
    _transactions[transactionId] =
        existing.copyWith(isDeleted: true, updatedAt: nextTimestamp());
    _dirtyTransactions.add(transactionId);
  }

  @override
  Future<List<BudgetItem>> getBudgets(String uid, {String? month}) async {
    final list = _budgets.values.where((b) {
      if (b.uid != uid || b.isDeleted) return false;
      if (month != null && b.month != month) return false;
      return true;
    }).toList()
      ..sort((a, b) {
        if (a.isOverall != b.isOverall) return a.isOverall ? -1 : 1;
        return a.month.compareTo(b.month);
      });
    return list;
  }

  @override
  Future<void> upsertBudget(BudgetItem budget) async {
    final normalizedCat =
        (budget.categoryId == null || budget.categoryId!.isEmpty)
            ? null
            : budget.categoryId;
    BudgetItem? duplicate;
    for (final existing in _budgets.values) {
      final existingCat =
          (existing.categoryId == null || existing.categoryId!.isEmpty)
              ? null
              : existing.categoryId;
      if (existing.uid == budget.uid &&
          !existing.isDeleted &&
          existing.month == budget.month &&
          existingCat == normalizedCat &&
          existing.id != budget.id) {
        duplicate = existing;
        break;
      }
    }
    final ts = nextTimestamp();
    if (duplicate != null) {
      _budgets[duplicate.id] = duplicate.copyWith(
        limitAmount: budget.limitAmount,
        updatedAt: ts,
      );
      _dirtyBudgets.add(duplicate.id);
      return;
    }
    _budgets[budget.id] = budget.copyWith(
      clearCategoryId: normalizedCat == null,
      categoryId: normalizedCat,
      updatedAt: ts,
    );
    _dirtyBudgets.add(budget.id);
  }

  @override
  Future<void> deleteBudget({
    required String uid,
    required String budgetId,
  }) async {
    final existing = _budgets[budgetId];
    if (existing == null || existing.uid != uid) return;
    _budgets[budgetId] =
        existing.copyWith(isDeleted: true, updatedAt: nextTimestamp());
    _dirtyBudgets.add(budgetId);
  }

  @override
  Future<List<SavingsGoal>> getSavingsGoals(String uid) async {
    final list = _goals.values
        .where((g) => g.uid == uid && !g.isDeleted)
        .toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    return list;
  }

  @override
  Future<void> upsertSavingsGoal(SavingsGoal goal) async {
    _goals[goal.id] = goal.copyWith(updatedAt: nextTimestamp());
    _dirtyGoals.add(goal.id);
  }

  @override
  Future<void> deleteSavingsGoal({
    required String uid,
    required String goalId,
  }) async {
    final existing = _goals[goalId];
    if (existing == null || existing.uid != uid) return;
    _goals[goalId] =
        existing.copyWith(isDeleted: true, updatedAt: nextTimestamp());
    _dirtyGoals.add(goalId);
  }

  @override
  Future<List<RecurringRule>> getRecurringRules(String uid) async {
    final list = _recurringRules.values
        .where((r) => r.uid == uid && !r.isDeleted)
        .toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return list;
  }

  @override
  Future<void> upsertRecurringRule(RecurringRule rule) async {
    _recurringRules[rule.id] = rule.copyWith(updatedAt: nextTimestamp());
    _dirtyRecurringRules.add(rule.id);
  }

  @override
  Future<void> deleteRecurringRule({
    required String uid,
    required String ruleId,
  }) async {
    final existing = _recurringRules[ruleId];
    if (existing == null || existing.uid != uid) return;
    _recurringRules[ruleId] =
        existing.copyWith(isDeleted: true, updatedAt: nextTimestamp());
    _dirtyRecurringRules.add(ruleId);
  }

  @override
  Future<SyncBundle> getModifiedSince({
    required String uid,
    required int sinceMs,
  }) async {
    return SyncBundle(
      categories: _categories.values
          .where(
            (c) =>
                c.uid == uid &&
                (_dirtyCategories.contains(c.id) || c.updatedAt > sinceMs),
          )
          .toList(),
      transactions: _transactions.values
          .where(
            (t) =>
                t.uid == uid &&
                (_dirtyTransactions.contains(t.id) || t.updatedAt > sinceMs),
          )
          .toList(),
      budgets: _budgets.values
          .where(
            (b) =>
                b.uid == uid &&
                (_dirtyBudgets.contains(b.id) || b.updatedAt > sinceMs),
          )
          .toList(),
      goals: _goals.values
          .where(
            (g) =>
                g.uid == uid &&
                (_dirtyGoals.contains(g.id) || g.updatedAt > sinceMs),
          )
          .toList(),
      recurringRules: _recurringRules.values
          .where(
            (r) =>
                r.uid == uid &&
                (_dirtyRecurringRules.contains(r.id) || r.updatedAt > sinceMs),
          )
          .toList(),
    );
  }

  @override
  Future<void> markSynced({
    required String uid,
    required SyncBundle bundle,
  }) async {
    for (final c in bundle.categories) {
      final cur = _categories[c.id];
      if (cur != null && cur.uid == uid && cur.updatedAt <= c.updatedAt) {
        _dirtyCategories.remove(c.id);
      }
    }
    for (final t in bundle.transactions) {
      final cur = _transactions[t.id];
      if (cur != null && cur.uid == uid && cur.updatedAt <= t.updatedAt) {
        _dirtyTransactions.remove(t.id);
      }
    }
    for (final b in bundle.budgets) {
      final cur = _budgets[b.id];
      if (cur != null && cur.uid == uid && cur.updatedAt <= b.updatedAt) {
        _dirtyBudgets.remove(b.id);
      }
    }
    for (final g in bundle.goals) {
      final cur = _goals[g.id];
      if (cur != null && cur.uid == uid && cur.updatedAt <= g.updatedAt) {
        _dirtyGoals.remove(g.id);
      }
    }
    for (final r in bundle.recurringRules) {
      final cur = _recurringRules[r.id];
      if (cur != null && cur.uid == uid && cur.updatedAt <= r.updatedAt) {
        _dirtyRecurringRules.remove(r.id);
      }
    }
  }

  @override
  Future<int> mergeRemoteChanges({
    required String uid,
    required SyncBundle bundle,
  }) async {
    int applied = 0;

    for (final c in bundle.categories) {
      if (c.uid != uid) continue;
      final local = _categories[c.id];
      if (local != null && c.updatedAt < local.updatedAt) continue;
      if (local != null &&
          c.updatedAt == local.updatedAt &&
          local.name == c.name &&
          local.iconCode == c.iconCode &&
          local.colorValue == c.colorValue &&
          local.isCustom == c.isCustom &&
          local.isDeleted == c.isDeleted) {
        continue;
      }

      if (!c.isDeleted && c.isCustom) {
        final normName = c.name.trim().toLowerCase();
        final dups = _categories.values
            .where(
              (e) =>
                  e.uid == uid &&
                  e.isCustom &&
                  !e.isDeleted &&
                  e.id != c.id &&
                  e.name.trim().toLowerCase() == normName,
            )
            .toList();
        bool tombstonedIncoming = false;
        for (final dup in dups) {
          if (c.updatedAt > _clock) _clock = c.updatedAt;
          if (dup.updatedAt > _clock) _clock = dup.updatedAt;
          final ts = nextTimestamp();
          if (dup.updatedAt > c.updatedAt) {
            _categories[c.id] = c.copyWith(isDeleted: true, updatedAt: ts);
            _dirtyCategories.add(c.id);
            for (final entry in _transactions.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == c.id) {
                _transactions[entry.key] =
                    entry.value.copyWith(categoryId: dup.id, updatedAt: ts);
                _dirtyTransactions.add(entry.key);
              }
            }
            for (final entry in _budgets.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == c.id) {
                _budgets[entry.key] =
                    entry.value.copyWith(isDeleted: true, updatedAt: ts);
                _dirtyBudgets.add(entry.key);
              }
            }
            for (final entry in _recurringRules.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == c.id) {
                _recurringRules[entry.key] =
                    entry.value.copyWith(categoryId: dup.id, updatedAt: ts);
                _dirtyRecurringRules.add(entry.key);
              }
            }
            tombstonedIncoming = true;
            applied++;
            break;
          } else {
            _categories[dup.id] = dup.copyWith(isDeleted: true, updatedAt: ts);
            _dirtyCategories.add(dup.id);
            for (final entry in _transactions.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == dup.id) {
                _transactions[entry.key] =
                    entry.value.copyWith(categoryId: c.id, updatedAt: ts);
                _dirtyTransactions.add(entry.key);
              }
            }
            for (final entry in _budgets.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == dup.id) {
                _budgets[entry.key] =
                    entry.value.copyWith(isDeleted: true, updatedAt: ts);
                _dirtyBudgets.add(entry.key);
              }
            }
            for (final entry in _recurringRules.entries.toList()) {
              if (entry.value.uid == uid &&
                  !entry.value.isDeleted &&
                  entry.value.categoryId == dup.id) {
                _recurringRules[entry.key] =
                    entry.value.copyWith(categoryId: c.id, updatedAt: ts);
                _dirtyRecurringRules.add(entry.key);
              }
            }
          }
        }
        if (tombstonedIncoming) continue;
      }

      _categories[c.id] = c;
      _dirtyCategories.remove(c.id);
      applied++;
    }

    for (final t in bundle.transactions) {
      if (t.uid != uid) continue;
      final local = _transactions[t.id];
      if (local != null && t.updatedAt < local.updatedAt) continue;

      TransactionItem merged = t;
      if (local != null) {
        if (t.updatedAt == local.updatedAt) {
          final missingThumb =
              local.receiptThumbBase64 == null && t.receiptThumbBase64 != null;
          final deletedChanged = local.isDeleted != t.isDeleted;
          if (!missingThumb && !deletedChanged) {
            continue;
          }
        }
        if (t.receiptThumbBase64 == null &&
            local.receiptThumbBase64 != null &&
            t.receiptFile == local.receiptFile) {
          merged = t.copyWith(receiptThumbBase64: local.receiptThumbBase64);
        }
      }

      _transactions[t.id] = merged;
      _dirtyTransactions.remove(t.id);
      applied++;
    }

    for (final b in bundle.budgets) {
      if (b.uid != uid) continue;
      final normalizedCat =
          (b.categoryId == null || b.categoryId!.isEmpty) ? null : b.categoryId;
      final local = _budgets[b.id];
      if (local != null && b.updatedAt < local.updatedAt) continue;
      if (local != null) {
        final localCat = (local.categoryId == null || local.categoryId!.isEmpty)
            ? null
            : local.categoryId;
        if (b.updatedAt == local.updatedAt &&
            local.limitAmount == b.limitAmount &&
            local.isDeleted == b.isDeleted &&
            local.month == b.month &&
            localCat == normalizedCat) {
          continue;
        }
      }

      if (!b.isDeleted) {
        final conflictingIds = <String>[];
        bool newerLocalExists = false;
        for (final existing in _budgets.values) {
          final existingCat =
              (existing.categoryId == null || existing.categoryId!.isEmpty)
                  ? null
                  : existing.categoryId;
          if (existing.uid == uid &&
              !existing.isDeleted &&
              existing.id != b.id &&
              existing.month == b.month &&
              existingCat == normalizedCat) {
            if (existing.updatedAt > b.updatedAt) {
              newerLocalExists = true;
            } else {
              conflictingIds.add(existing.id);
            }
          }
        }
        if (newerLocalExists) {
          if (b.updatedAt > _clock) _clock = b.updatedAt;
          final ts = nextTimestamp();
          _budgets[b.id] = b.copyWith(
            clearCategoryId: normalizedCat == null,
            categoryId: normalizedCat,
            updatedAt: ts,
            isDeleted: true,
          );
          _dirtyBudgets.add(b.id);
          applied++;
          continue;
        }
        if (conflictingIds.isNotEmpty) {
          if (b.updatedAt > _clock) _clock = b.updatedAt;
          final ts = nextTimestamp();
          for (final dupId in conflictingIds) {
            final dup = _budgets[dupId]!;
            _budgets[dupId] = dup.copyWith(isDeleted: true, updatedAt: ts);
            _dirtyBudgets.add(dupId);
          }
        }
      }

      _budgets[b.id] = b.copyWith(
        clearCategoryId: normalizedCat == null,
        categoryId: normalizedCat,
      );
      _dirtyBudgets.remove(b.id);
      applied++;
    }

    for (final g in bundle.goals) {
      if (g.uid != uid) continue;
      final local = _goals[g.id];
      if (local != null && g.updatedAt < local.updatedAt) continue;
      if (local != null &&
          g.updatedAt == local.updatedAt &&
          local.title == g.title &&
          local.targetAmount == g.targetAmount &&
          local.currentAmount == g.currentAmount &&
          local.deadline.millisecondsSinceEpoch ==
              g.deadline.millisecondsSinceEpoch &&
          local.isDeleted == g.isDeleted) {
        continue;
      }
      _goals[g.id] = g;
      _dirtyGoals.remove(g.id);
      applied++;
    }

    for (final r in bundle.recurringRules) {
      if (r.uid != uid) continue;
      final local = _recurringRules[r.id];
      if (local != null && r.updatedAt < local.updatedAt) continue;
      if (local != null &&
          r.updatedAt == local.updatedAt &&
          local.title == r.title &&
          local.amount == r.amount &&
          local.categoryId == r.categoryId &&
          local.type == r.type &&
          local.frequency == r.frequency &&
          local.nextDueDate.millisecondsSinceEpoch ==
              r.nextDueDate.millisecondsSinceEpoch &&
          local.isActive == r.isActive &&
          local.isDeleted == r.isDeleted) {
        continue;
      }
      _recurringRules[r.id] = r;
      _dirtyRecurringRules.remove(r.id);
      applied++;
    }

    final maxRemote = bundle.maxUpdatedAt(_clock);
    if (maxRemote > _clock) {
      _clock = maxRemote;
    }
    return applied;
  }
}
