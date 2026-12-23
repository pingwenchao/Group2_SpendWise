import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';
import 'spendwise_repository.dart';

/// Deterministic in-memory [SpendWiseRepository] for unit tests, widget tests,
/// and parallel frontend development before SQLite/Firestore integration.
class FakeSpendWiseRepository implements SpendWiseRepository {
  final Map<String, UserProfile> _profiles = {};
  final Map<String, CategoryItem> _categories = {};
  final Map<String, TransactionItem> _transactions = {};
  final Map<String, BudgetItem> _budgets = {};
  final Map<String, SavingsGoal> _goals = {};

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
    _profiles[profile.uid] = profile.copyWith(updatedAt: nextTimestamp());
  }

  @override
  Future<void> seedDefaultCategories(String uid) async {
    final hasAny = _categories.values.any((c) => c.uid == uid && !c.isCustom);
    if (hasAny) return;
    final ts = nextTimestamp();
    for (final cat in CategoryItem.defaultCategoriesForUser(uid, updatedAt: ts)) {
      _categories.putIfAbsent(cat.id, () => cat);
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

    for (final entry in _transactions.entries.toList()) {
      final tx = entry.value;
      if (tx.uid == uid && !tx.isDeleted && tx.categoryId == categoryId) {
        _transactions[entry.key] =
            tx.copyWith(categoryId: otherId, updatedAt: ts);
      }
    }

    for (final entry in _budgets.entries.toList()) {
      final b = entry.value;
      if (b.uid == uid && !b.isDeleted && b.categoryId == categoryId) {
        _budgets[entry.key] = b.copyWith(isDeleted: true, updatedAt: ts);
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
    // Prevent duplicate active budgets for the same (uid, month, categoryId).
    BudgetItem? duplicate;
    for (final existing in _budgets.values) {
      if (existing.uid == budget.uid &&
          !existing.isDeleted &&
          existing.month == budget.month &&
          existing.categoryId == budget.categoryId &&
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
      return;
    }
    _budgets[budget.id] = budget.copyWith(updatedAt: ts);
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
  }

  @override
  Future<SyncBundle> getModifiedSince({
    required String uid,
    required int sinceMs,
  }) async {
    return SyncBundle(
      categories: _categories.values
          .where((c) => c.uid == uid && c.updatedAt > sinceMs)
          .toList(),
      transactions: _transactions.values
          .where((t) => t.uid == uid && t.updatedAt > sinceMs)
          .toList(),
      budgets: _budgets.values
          .where((b) => b.uid == uid && b.updatedAt > sinceMs)
          .toList(),
      goals: _goals.values
          .where((g) => g.uid == uid && g.updatedAt > sinceMs)
          .toList(),
    );
  }

  @override
  Future<void> mergeRemoteChanges({
    required String uid,
    required SyncBundle bundle,
  }) async {
    for (final c in bundle.categories) {
      if (c.uid != uid) continue;
      final local = _categories[c.id];
      if (local == null || c.updatedAt >= local.updatedAt) {
        _categories[c.id] = c;
      }
    }
    for (final t in bundle.transactions) {
      if (t.uid != uid) continue;
      final local = _transactions[t.id];
      if (local == null || t.updatedAt >= local.updatedAt) {
        _transactions[t.id] = t;
      }
    }
    for (final b in bundle.budgets) {
      if (b.uid != uid) continue;
      final local = _budgets[b.id];
      if (local != null && b.updatedAt < local.updatedAt) continue;

      if (!b.isDeleted) {
        final normalizedCat =
            (b.categoryId == null || b.categoryId!.isEmpty) ? null : b.categoryId;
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
          _budgets[b.id] = b.copyWith(isDeleted: true);
          continue;
        }
        for (final dupId in conflictingIds) {
          final dup = _budgets[dupId]!;
          _budgets[dupId] = dup.copyWith(isDeleted: true);
        }
      }

      _budgets[b.id] = b;
    }
    for (final g in bundle.goals) {
      if (g.uid != uid) continue;
      final local = _goals[g.id];
      if (local == null || g.updatedAt >= local.updatedAt) {
        _goals[g.id] = g;
      }
    }
    final maxRemote = bundle.maxUpdatedAt(_clock);
    if (maxRemote > _clock) {
      _clock = maxRemote;
    }
  }
}
