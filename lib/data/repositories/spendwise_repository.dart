import '../../models/budget_item.dart';
import '../../models/category_item.dart';
import '../../models/recurring_rule.dart';
import '../../models/savings_goal.dart';
import '../../models/transaction_item.dart';
import '../../models/user_profile.dart';

/// Delta payload of synced entities (including soft-deleted tombstones).
class SyncBundle {
  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<BudgetItem> budgets;
  final List<SavingsGoal> goals;
  final List<RecurringRule> recurringRules;

  const SyncBundle({
    this.categories = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.goals = const [],
    this.recurringRules = const [],
  });

  bool get isEmpty =>
      categories.isEmpty &&
      transactions.isEmpty &&
      budgets.isEmpty &&
      goals.isEmpty &&
      recurringRules.isEmpty;

  int get totalCount =>
      categories.length +
      transactions.length +
      budgets.length +
      goals.length +
      recurringRules.length;

  /// Computes the largest `updatedAt` timestamp across all records in the bundle.
  int maxUpdatedAt(int fallback) {
    int result = fallback;
    for (final c in categories) {
      if (c.updatedAt > result) result = c.updatedAt;
    }
    for (final t in transactions) {
      if (t.updatedAt > result) result = t.updatedAt;
    }
    for (final b in budgets) {
      if (b.updatedAt > result) result = b.updatedAt;
    }
    for (final g in goals) {
      if (g.updatedAt > result) result = g.updatedAt;
    }
    for (final r in recurringRules) {
      if (r.updatedAt > result) result = r.updatedAt;
    }
    return result;
  }
}

/// Frozen repository contract separating UI/ViewModels from SQLite & Firestore.
///
/// All active read queries must isolate records per `uid` and exclude
/// soft-deleted rows (`isDeleted == false`).
abstract class SpendWiseRepository {
  // User Profile
  Future<UserProfile?> getUserProfile(String uid);
  Future<void> upsertUserProfile(UserProfile profile);

  // Categories
  Future<void> seedDefaultCategories(String uid);
  Future<List<CategoryItem>> getCategories(String uid);
  Future<void> upsertCategory(CategoryItem category);

  /// Atomically soft-deletes a custom category, reassigns its linked
  /// transactions to the user's `Other` category, and soft-deletes any
  /// budgets targeting that category.
  Future<void> deleteCustomCategory({
    required String uid,
    required String categoryId,
  });

  // Transactions
  Future<List<TransactionItem>> getTransactions(String uid);
  Future<void> upsertTransaction(TransactionItem transaction);
  Future<void> deleteTransaction({
    required String uid,
    required String transactionId,
  });

  // Budgets (nullable categoryId = overall monthly budget)
  Future<List<BudgetItem>> getBudgets(String uid, {String? month});
  Future<void> upsertBudget(BudgetItem budget);
  Future<void> deleteBudget({
    required String uid,
    required String budgetId,
  });

  // Savings Goals
  Future<List<SavingsGoal>> getSavingsGoals(String uid);
  Future<void> upsertSavingsGoal(SavingsGoal goal);
  Future<void> deleteSavingsGoal({
    required String uid,
    required String goalId,
  });

  // Recurring Bills & Subscriptions
  Future<List<RecurringRule>> getRecurringRules(String uid);
  Future<void> upsertRecurringRule(RecurringRule rule);
  Future<void> deleteRecurringRule({
    required String uid,
    required String ruleId,
  });

  // Incremental Sync
  Future<SyncBundle> getModifiedSince({
    required String uid,
    required int sinceMs,
  });

  /// Marks rows inside [bundle] as synced (`needsSync = 0`) when their local
  /// `updatedAt` has not advanced since upload started.
  Future<void> markSynced({
    required String uid,
    required SyncBundle bundle,
  });

  /// Merges remote records using Last-Write-Wins rules and returns the count
  /// of rows actually inserted or updated locally.
  Future<int> mergeRemoteChanges({
    required String uid,
    required SyncBundle bundle,
  });
}
