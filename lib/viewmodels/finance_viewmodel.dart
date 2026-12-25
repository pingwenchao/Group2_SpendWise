import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/repositories/spendwise_repository.dart';
import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/recurring_rule.dart';
import '../models/savings_goal.dart';
import '../models/transaction_item.dart';
import '../services/budget_alert_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';

/// Core MVVM ViewModel managing SpendWise's financial state, monthly metrics,
/// history filters, budgets, custom categories, and savings goals.
class FinanceViewModel extends ChangeNotifier {
  static const Uuid _uuid = Uuid();
  static const double maxTransactionAmount = 999999.99;
  static const double maxBudgetAmount = 999999.99;
  static const double maxSavingsGoalAmount = 9999999.99;

  final SpendWiseRepository _repository;
  final DateTime Function() _nowProvider;
  final VoidCallback? _onDataMutated;

  bool _isLoading = false;
  String? _errorMessage;
  String? _activeUid;
  late String _selectedMonth;

  List<CategoryItem> _categories = const [];
  Map<String, CategoryItem> _categoryById = const {};
  List<TransactionItem> _transactions = const [];
  List<BudgetItem> _allBudgets = const [];
  List<SavingsGoal> _savingsGoals = const [];
  List<RecurringRule> _recurringRules = const [];

  String _searchQuery = '';
  TransactionType? _filterType;
  String? _filterCategoryId;
  bool _filterSelectedMonthOnly = true;
  bool _filterWithReceiptOnly = false;

  FinanceViewModel({
    required this._repository,
    DateTime Function()? nowProvider,
    this._onDataMutated,
  }) : _nowProvider = nowProvider ?? DateTime.now {
    _selectedMonth = SpendWiseFormatters.formatMonthKey(_nowProvider());
  }

  // ---------------------------------------------------------------------------
  // State & Collection Getters
  // ---------------------------------------------------------------------------

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get activeUid => _activeUid;
  String get selectedMonth => _selectedMonth;

  List<CategoryItem> get categories => List.unmodifiable(_categories);
  Map<String, CategoryItem> get categoryById => Map.unmodifiable(_categoryById);
  List<TransactionItem> get transactions => List.unmodifiable(_transactions);

  List<TransactionItem> get monthTransactions => List.unmodifiable(
        _transactions.where((t) => t.monthKey == _selectedMonth),
      );

  List<TransactionItem> get recentMonthTransactions =>
      List.unmodifiable(monthTransactions.take(6));

  List<TransactionItem> get filteredHistoryTransactions {
    final query = _searchQuery.trim().toLowerCase();
    return List.unmodifiable(
      _transactions.where((tx) {
        if (_filterSelectedMonthOnly && tx.monthKey != _selectedMonth) {
          return false;
        }
        if (_filterType != null && tx.type != _filterType) {
          return false;
        }
        if (_filterCategoryId != null &&
            _filterCategoryId!.isNotEmpty &&
            tx.categoryId != _filterCategoryId) {
          return false;
        }
        if (_filterWithReceiptOnly && !tx.hasReceipt) {
          return false;
        }
        if (query.isNotEmpty) {
          final noteMatch = tx.note.toLowerCase().contains(query);
          final categoryName =
              _categoryById[tx.categoryId]?.name.toLowerCase() ?? '';
          final categoryMatch = categoryName.contains(query);
          final amountMatch = tx.amount.toStringAsFixed(2).contains(query);
          if (!noteMatch && !categoryMatch && !amountMatch) {
            return false;
          }
        }
        return true;
      }),
    );
  }

  /// Active budgets for [monthKey], overall budget first.
  List<BudgetItem> budgetsForMonth(String monthKey) {
    final list =
        _allBudgets.where((b) => b.month == monthKey).toList()
          ..sort((a, b) {
            if (a.isOverall != b.isOverall) return a.isOverall ? -1 : 1;
            return spentForBudget(b).compareTo(spentForBudget(a));
          });
    return List.unmodifiable(list);
  }

  /// Active budgets for [selectedMonth], overall budget first.
  List<BudgetItem> get budgets => budgetsForMonth(_selectedMonth);

  BudgetItem? get overallBudget {
    for (final b in _allBudgets) {
      if (b.month == _selectedMonth && b.isOverall) return b;
    }
    return null;
  }

  List<BudgetItem> get categoryBudgets =>
      List.unmodifiable(budgets.where((b) => !b.isOverall));

  List<SavingsGoal> get savingsGoals => List.unmodifiable(_savingsGoals);

  List<RecurringRule> get recurringRules => List.unmodifiable(_recurringRules);

  List<RecurringRule> get upcomingDueRules {
    final now = _nowProvider();
    final due = _recurringRules
        .where((r) => r.isDueWithinDays(now, days: 7))
        .toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return List.unmodifiable(due);
  }

  // ---------------------------------------------------------------------------
  // Filter Getters
  // ---------------------------------------------------------------------------

  String get searchQuery => _searchQuery;
  TransactionType? get filterType => _filterType;
  String? get filterCategoryId => _filterCategoryId;
  bool get filterSelectedMonthOnly => _filterSelectedMonthOnly;
  bool get filterWithReceiptOnly => _filterWithReceiptOnly;

  bool get hasActiveHistoryFilters =>
      _searchQuery.trim().isNotEmpty ||
      _filterType != null ||
      (_filterCategoryId != null && _filterCategoryId!.isNotEmpty) ||
      !_filterSelectedMonthOnly ||
      _filterWithReceiptOnly;

  // ---------------------------------------------------------------------------
  // Monthly Financial Metrics & Analytics Getters
  // ---------------------------------------------------------------------------

  double get totalIncome {
    int sen = 0;
    for (final tx in _transactions) {
      if (tx.monthKey == _selectedMonth && tx.type == TransactionType.income) {
        sen += (tx.amount * 100).round();
      }
    }
    return sen / 100.0;
  }

  double get totalExpense {
    int sen = 0;
    for (final tx in _transactions) {
      if (tx.monthKey == _selectedMonth && tx.type == TransactionType.expense) {
        sen += (tx.amount * 100).round();
      }
    }
    return sen / 100.0;
  }

  double get netBalance {
    final incomeSen = (totalIncome * 100).round();
    final expenseSen = (totalExpense * 100).round();
    return (incomeSen - expenseSen) / 100.0;
  }

  double get dailyAverageExpense {
    final expense = totalExpense;
    if (expense <= 0) return 0.0;

    final parsed = SpendWiseFormatters.parseMonthKey(_selectedMonth);
    if (parsed == null) return 0.0;

    final daysInMonth = DateTime(parsed.year, parsed.month + 1, 0).day;
    final now = _nowProvider();
    final currentKey = SpendWiseFormatters.formatMonthKey(now);

    final divisor = _selectedMonth == currentKey
        ? now.day.clamp(1, daysInMonth)
        : daysInMonth;
    if (divisor <= 0) return 0.0;
    return expense / divisor;
  }

  int get savingsRatePercent {
    final income = totalIncome;
    if (income <= 0) return 0;
    return (((income - totalExpense) / income) * 100).round();
  }

  Map<String, double> get expenseByCategory =>
      _totalsByCategory(TransactionType.expense);

  Map<String, double> get incomeByCategory =>
      _totalsByCategory(TransactionType.income);

  ({CategoryItem category, double amount})? get topExpenseCategory {
    final breakdown = expenseByCategory;
    if (breakdown.isEmpty) return null;
    for (final entry in breakdown.entries) {
      if (entry.value <= 0) continue;
      final cat = _categoryById[entry.key];
      if (cat != null) {
        return (category: cat, amount: entry.value);
      }
    }
    return null;
  }

  List<({String monthKey, String label, double income, double expense})>
      get sixMonthTrend {
    final anchor =
        SpendWiseFormatters.parseMonthKey(_selectedMonth) ?? _nowProvider();
    final keys = <String>[
      for (int offset = 5; offset >= 0; offset--)
        SpendWiseFormatters.formatMonthKey(
          DateTime(anchor.year, anchor.month - offset, 1),
        ),
    ];

    final incomeSen = <String, int>{for (final k in keys) k: 0};
    final expenseSen = <String, int>{for (final k in keys) k: 0};

    for (final tx in _transactions) {
      final key = tx.monthKey;
      if (!incomeSen.containsKey(key)) continue;
      final sen = (tx.amount * 100).round();
      if (tx.type == TransactionType.income) {
        incomeSen[key] = (incomeSen[key] ?? 0) + sen;
      } else {
        expenseSen[key] = (expenseSen[key] ?? 0) + sen;
      }
    }

    return [
      for (final key in keys)
        (
          monthKey: key,
          label: SpendWiseFormatters.formatShortMonthLabel(key),
          income: (incomeSen[key] ?? 0) / 100.0,
          expense: (expenseSen[key] ?? 0) / 100.0,
        ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Budget Evaluation Helpers (Self-Contained for Standalone Compilation)
  // ---------------------------------------------------------------------------

  double spentForBudget(BudgetItem budget) {
    int sen = 0;
    for (final tx in _transactions) {
      if (tx.type != TransactionType.expense || tx.monthKey != budget.month) {
        continue;
      }
      if (budget.isOverall || tx.categoryId == budget.categoryId) {
        sen += (tx.amount * 100).round();
      }
    }
    return sen / 100.0;
  }

  double ratioForBudget(BudgetItem budget) {
    if (budget.limitAmount <= 0) return 0.0;
    final spentSen = (spentForBudget(budget) * 100).round();
    final limitSen = (budget.limitAmount * 100).round();
    if (limitSen <= 0) return 0.0;
    return spentSen / limitSen;
  }

  int percentForBudget(BudgetItem budget) {
    if (budget.limitAmount <= 0) return 0;
    final spentSen = (spentForBudget(budget) * 100).round();
    final limitSen = (budget.limitAmount * 100).round();
    if (limitSen <= 0) return 0;
    return (spentSen * 100) ~/ limitSen;
  }

  SpendWiseStatus statusForBudget(BudgetItem budget) =>
      BudgetAlertService.classify(spentForBudget(budget), budget.limitAmount);

  double? get overallBudgetProgress {
    final overall = overallBudget;
    if (overall == null || overall.limitAmount <= 0) return null;
    return ratioForBudget(overall);
  }

  SpendWiseStatus get overallBudgetStatus {
    final overall = overallBudget;
    if (overall != null) return statusForBudget(overall);
    if (totalIncome > 0 && totalExpense > totalIncome) {
      return SpendWiseStatus.overBudget;
    }
    return SpendWiseStatus.onTrack;
  }

  String get overallBudgetStatusLabel {
    final overall = overallBudget;
    if (overall != null) {
      final status = statusForBudget(overall);
      final pct = percentForBudget(overall);
      return '${status.label} ($pct%)';
    }
    if (totalIncome > 0 && totalExpense > totalIncome) {
      return 'Spending exceeds income';
    }
    return 'On Track';
  }

  List<BudgetItem> get alertedBudgets => List.unmodifiable(
        budgets.where((b) => statusForBudget(b) != SpendWiseStatus.onTrack),
      );

  // ---------------------------------------------------------------------------
  // Lifecycle & Account Binding
  // ---------------------------------------------------------------------------

  Future<void> bindUser(String? uid) async {
    final normalized = uid?.trim();
    _activeUid =
        (normalized != null && normalized.isNotEmpty) ? normalized : null;

    // Immediately clear previous account data to preserve strict UID isolation.
    _categories = const [];
    _categoryById = const {};
    _transactions = const [];
    _allBudgets = const [];
    _savingsGoals = const [];
    _recurringRules = const [];
    _errorMessage = null;
    _searchQuery = '';
    _filterType = null;
    _filterCategoryId = null;
    _filterSelectedMonthOnly = true;
    _filterWithReceiptOnly = false;

    final boundUid = _activeUid;
    if (boundUid == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      await _repository.seedDefaultCategories(boundUid);
      if (_activeUid != boundUid) return;
      await refreshAll();
    } catch (e) {
      if (_activeUid != boundUid) return;
      _errorMessage = 'Unable to load account records: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    final uid = _activeUid;
    if (uid == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _repository.getCategories(uid),
        _repository.getTransactions(uid),
        _repository.getBudgets(uid),
        _repository.getSavingsGoals(uid),
        _repository.getRecurringRules(uid),
      ]);

      if (_activeUid != uid) return;

      final loadedCategories = results[0] as List<CategoryItem>;
      final loadedTransactions = results[1] as List<TransactionItem>;
      final loadedBudgets = results[2] as List<BudgetItem>;
      final loadedGoals = results[3] as List<SavingsGoal>;
      final loadedRecurring = results[4] as List<RecurringRule>;

      _categories = loadedCategories;
      _categoryById = {for (final c in loadedCategories) c.id: c};
      _transactions = loadedTransactions;
      _allBudgets = loadedBudgets;
      _savingsGoals = loadedGoals;
      _recurringRules = loadedRecurring;

      if (_filterCategoryId != null &&
          !_categoryById.containsKey(_filterCategoryId)) {
        _filterCategoryId = null;
      }
    } catch (e) {
      if (_activeUid != uid) return;
      _errorMessage = 'Failed to refresh records: $e';
    } finally {
      if (_activeUid == uid) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Month Navigation & History Filters
  // ---------------------------------------------------------------------------

  void previousMonth() {
    final current =
        SpendWiseFormatters.parseMonthKey(_selectedMonth) ?? _nowProvider();
    _selectedMonth = SpendWiseFormatters.formatMonthKey(
      DateTime(current.year, current.month - 1, 1),
    );
    notifyListeners();
  }

  void nextMonth() {
    final current =
        SpendWiseFormatters.parseMonthKey(_selectedMonth) ?? _nowProvider();
    _selectedMonth = SpendWiseFormatters.formatMonthKey(
      DateTime(current.year, current.month + 1, 1),
    );
    notifyListeners();
  }

  void setSelectedMonth(String monthKey) {
    if (SpendWiseFormatters.parseMonthKey(monthKey) == null) return;
    if (_selectedMonth == monthKey) return;
    _selectedMonth = monthKey;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    if (_searchQuery == q) return;
    _searchQuery = q;
    notifyListeners();
  }

  void setFilterType(TransactionType? type) {
    if (_filterType == type) return;
    _filterType = type;
    notifyListeners();
  }

  void setFilterCategoryId(String? categoryId) {
    final normalized =
        (categoryId != null && categoryId.isNotEmpty) ? categoryId : null;
    if (_filterCategoryId == normalized) return;
    _filterCategoryId = normalized;
    notifyListeners();
  }

  void setFilterSelectedMonthOnly(bool selectedMonthOnly) {
    if (_filterSelectedMonthOnly == selectedMonthOnly) return;
    _filterSelectedMonthOnly = selectedMonthOnly;
    notifyListeners();
  }

  void setFilterWithReceiptOnly(bool withReceiptOnly) {
    if (_filterWithReceiptOnly == withReceiptOnly) return;
    _filterWithReceiptOnly = withReceiptOnly;
    notifyListeners();
  }

  void clearHistoryFilters() {
    _searchQuery = '';
    _filterType = null;
    _filterCategoryId = null;
    _filterSelectedMonthOnly = true;
    _filterWithReceiptOnly = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Transactions CRUD
  // ---------------------------------------------------------------------------

  Future<TransactionItem> saveTransaction({
    String? id,
    required TransactionType type,
    required double amount,
    required String categoryId,
    required DateTime date,
    required String note,
    String? receiptFile,
    String? receiptThumbBase64,
    double? originalAmount,
    String? originalCurrency,
  }) async {
    final uid = _requireUid();
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError('Transaction amount must be greater than zero.');
    }
    if (amount > maxTransactionAmount) {
      throw ArgumentError(
        'Transaction amount cannot exceed ${SpendWiseFormatters.formatMoney(maxTransactionAmount)}.',
      );
    }

    final resolvedCategoryId = _categoryById.containsKey(categoryId)
        ? categoryId
        : CategoryItem.otherCategoryIdFor(uid);

    final hasOrig = originalAmount != null &&
        originalAmount.isFinite &&
        originalAmount > 0 &&
        originalCurrency != null &&
        originalCurrency.trim().isNotEmpty;

    final item = TransactionItem(
      id: (id != null && id.trim().isNotEmpty) ? id.trim() : _uuid.v4(),
      uid: uid,
      type: type,
      amount: (amount * 100).round() / 100.0,
      categoryId: resolvedCategoryId,
      date: date,
      note: note.trim(),
      receiptFile:
          (receiptFile != null && receiptFile.trim().isNotEmpty)
              ? receiptFile.trim()
              : null,
      receiptThumbBase64:
          (receiptThumbBase64 != null && receiptThumbBase64.trim().isNotEmpty)
              ? receiptThumbBase64.trim()
              : null,
      originalAmount: hasOrig ? (originalAmount * 100).round() / 100.0 : null,
      originalCurrency: hasOrig ? originalCurrency.trim().toUpperCase() : null,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
      isDeleted: false,
    );

    await _repository.upsertTransaction(item);
    await refreshAll();
    _onDataMutated?.call();
    return item;
  }

  Future<void> deleteTransaction(String id) async {
    final uid = _requireUid();
    await _repository.deleteTransaction(uid: uid, transactionId: id);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> restoreTransaction(TransactionItem tx) async {
    final uid = _requireUid();
    if (tx.uid != uid) return;
    await _repository.upsertTransaction(
      tx.copyWith(
        isDeleted: false,
        updatedAt: _nowProvider().millisecondsSinceEpoch,
      ),
    );
    await refreshAll();
    _onDataMutated?.call();
  }

  // ---------------------------------------------------------------------------
  // Categories CRUD
  // ---------------------------------------------------------------------------

  Future<void> saveCategory({
    String? id,
    required String name,
    required int iconCode,
    required int colorValue,
  }) async {
    final uid = _requireUid();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }

    final existing = id != null ? _categoryById[id] : null;
    final category = CategoryItem(
      id: existing?.id ??
          ((id != null && id.trim().isNotEmpty) ? id.trim() : _uuid.v4()),
      uid: uid,
      name: trimmed,
      iconCode: iconCode,
      colorValue: colorValue,
      isCustom: existing?.isCustom ?? true,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
      isDeleted: false,
    );

    await _repository.upsertCategory(category);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> deleteCustomCategory(String id) async {
    final uid = _requireUid();
    await _repository.deleteCustomCategory(uid: uid, categoryId: id);
    if (_filterCategoryId == id) {
      _filterCategoryId = null;
    }
    await refreshAll();
    _onDataMutated?.call();
  }

  int transactionCountForCategory(String categoryId) {
    int count = 0;
    for (final tx in _transactions) {
      if (tx.categoryId == categoryId) count++;
    }
    return count;
  }

  // ---------------------------------------------------------------------------
  // Budgets CRUD
  // ---------------------------------------------------------------------------

  Future<void> saveBudget({
    String? id,
    String? categoryId,
    required double limitAmount,
  }) async {
    final uid = _requireUid();
    if (!limitAmount.isFinite || limitAmount <= 0) {
      throw ArgumentError('Budget limit must be greater than zero.');
    }
    if (limitAmount > maxBudgetAmount) {
      throw ArgumentError(
        'Budget limit cannot exceed ${SpendWiseFormatters.formatMoney(maxBudgetAmount)}.',
      );
    }

    final normalizedCategory =
        (categoryId != null && categoryId.trim().isNotEmpty)
            ? categoryId.trim()
            : null;

    final budget = BudgetItem(
      id: (id != null && id.trim().isNotEmpty) ? id.trim() : _uuid.v4(),
      uid: uid,
      categoryId: normalizedCategory,
      month: _selectedMonth,
      limitAmount: (limitAmount * 100).round() / 100.0,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
      isDeleted: false,
    );

    await _repository.upsertBudget(budget);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> deleteBudget(String id) async {
    final uid = _requireUid();
    await _repository.deleteBudget(uid: uid, budgetId: id);
    await refreshAll();
    _onDataMutated?.call();
  }

  // ---------------------------------------------------------------------------
  // Savings Goals CRUD (Pro)
  // ---------------------------------------------------------------------------

  Future<void> saveSavingsGoal({
    String? id,
    required String title,
    required double targetAmount,
    double? currentAmount,
    required DateTime deadline,
  }) async {
    final uid = _requireUid();
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Goal title cannot be empty.');
    }
    if (!targetAmount.isFinite || targetAmount <= 0) {
      throw ArgumentError('Target amount must be greater than zero.');
    }
    if (targetAmount > maxSavingsGoalAmount) {
      throw ArgumentError(
        'Target amount cannot exceed ${SpendWiseFormatters.formatMoney(maxSavingsGoalAmount)}.',
      );
    }
    if (currentAmount != null && (!currentAmount.isFinite || currentAmount < 0)) {
      throw ArgumentError('Current saved amount cannot be negative.');
    }
    if (currentAmount != null && currentAmount > maxSavingsGoalAmount) {
      throw ArgumentError(
        'Current saved amount cannot exceed ${SpendWiseFormatters.formatMoney(maxSavingsGoalAmount)}.',
      );
    }

    SavingsGoal? existing;
    if (id != null) {
      for (final g in _savingsGoals) {
        if (g.id == id) {
          existing = g;
          break;
        }
      }
    }

    final resolvedCurrent = currentAmount != null
        ? (currentAmount * 100).round() / 100.0
        : (existing?.currentAmount ?? 0.0);

    final goal = SavingsGoal(
      id: existing?.id ??
          ((id != null && id.trim().isNotEmpty) ? id.trim() : _uuid.v4()),
      uid: uid,
      title: trimmed,
      targetAmount: (targetAmount * 100).round() / 100.0,
      currentAmount: resolvedCurrent,
      deadline: deadline,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
      isDeleted: false,
    );

    await _repository.upsertSavingsGoal(goal);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> topUpSavingsGoal(String id, double addAmount) async {
    _requireUid();
    if (!addAmount.isFinite || addAmount <= 0) {
      throw ArgumentError('Top-up amount must be greater than zero.');
    }

    SavingsGoal? existing;
    for (final g in _savingsGoals) {
      if (g.id == id) {
        existing = g;
        break;
      }
    }
    if (existing == null) return;

    final nextCurrent =
        (((existing.currentAmount + addAmount) * 100).round()) / 100.0;
    if (nextCurrent > maxSavingsGoalAmount) {
      throw ArgumentError(
        'Total saved amount cannot exceed ${SpendWiseFormatters.formatMoney(maxSavingsGoalAmount)}.',
      );
    }

    final updated = existing.copyWith(
      currentAmount: nextCurrent,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
    );

    await _repository.upsertSavingsGoal(updated);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> deleteSavingsGoal(String id) async {
    final uid = _requireUid();
    await _repository.deleteSavingsGoal(uid: uid, goalId: id);
    await refreshAll();
    _onDataMutated?.call();
  }

  // ---------------------------------------------------------------------------
  // Recurring Bills & Subscriptions CRUD + Quick Pay
  // ---------------------------------------------------------------------------

  Future<RecurringRule> saveRecurringRule({
    String? id,
    required String title,
    required double amount,
    required String categoryId,
    TransactionType type = TransactionType.expense,
    required RecurringFrequency frequency,
    required DateTime nextDueDate,
    bool isActive = true,
  }) async {
    final uid = _requireUid();
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Title cannot be empty.');
    }
    if (!amount.isFinite || amount <= 0 || amount > maxTransactionAmount) {
      throw ArgumentError.value(amount, 'amount', 'Invalid recurring amount.');
    }
    final rule = RecurringRule(
      id: id ?? _uuid.v4(),
      uid: uid,
      title: trimmed,
      amount: (amount * 100).round() / 100.0,
      categoryId: categoryId,
      type: type,
      frequency: frequency,
      nextDueDate: DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day, 12, 0),
      isActive: isActive,
      updatedAt: _nowProvider().millisecondsSinceEpoch,
    );
    await _repository.upsertRecurringRule(rule);
    await refreshAll();
    _onDataMutated?.call();
    return rule;
  }

  Future<void> toggleRecurringRuleActive(String id, bool isActive) async {
    final uid = _requireUid();
    RecurringRule? existing;
    for (final r in _recurringRules) {
      if (r.id == id && r.uid == uid) {
        existing = r;
        break;
      }
    }
    if (existing == null) return;
    await _repository.upsertRecurringRule(
      existing.copyWith(
        isActive: isActive,
        updatedAt: _nowProvider().millisecondsSinceEpoch,
      ),
    );
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> deleteRecurringRule(String id) async {
    final uid = _requireUid();
    await _repository.deleteRecurringRule(uid: uid, ruleId: id);
    await refreshAll();
    _onDataMutated?.call();
  }

  Future<TransactionItem> markRecurringRulePaid(String ruleId) async {
    final uid = _requireUid();
    RecurringRule? existing;
    for (final r in _recurringRules) {
      if (r.id == ruleId && r.uid == uid) {
        existing = r;
        break;
      }
    }
    if (existing == null) {
      throw StateError('Recurring rule $ruleId not found.');
    }

    final now = _nowProvider();
    final tx = TransactionItem(
      id: _uuid.v4(),
      uid: uid,
      type: existing.type,
      amount: existing.amount,
      categoryId: existing.categoryId,
      date: now,
      note: existing.title,
      updatedAt: now.millisecondsSinceEpoch,
    );
    final advanced = existing.copyWith(
      nextDueDate: existing.frequency.nextDueDateAfter(existing.nextDueDate),
      updatedAt: now.millisecondsSinceEpoch,
    );

    await _repository.upsertTransaction(tx);
    await _repository.upsertRecurringRule(advanced);
    await refreshAll();
    _onDataMutated?.call();
    return tx;
  }

  // ---------------------------------------------------------------------------
  // Demo Student Data & Reset Tools
  // ---------------------------------------------------------------------------

  Future<void> seedDemoStudentData() async {
    final uid = _requireUid();
    await _repository.seedDefaultCategories(uid);

    final anchor =
        SpendWiseFormatters.parseMonthKey(_selectedMonth) ?? _nowProvider();
    final now = _nowProvider();
    final isAnchorCurrentMonth =
        SpendWiseFormatters.formatMonthKey(now) == _selectedMonth;
    final maxDay = isAnchorCurrentMonth
        ? now.day
        : DateTime(anchor.year, anchor.month + 1, 0).day;

    DateTime monthDate(int monthOffset, int preferredDay) {
      final base = DateTime(anchor.year, anchor.month + monthOffset, 1);
      final limitDay = monthOffset == 0
          ? maxDay
          : DateTime(base.year, base.month + 1, 0).day;
      final day = preferredDay.clamp(1, limitDay);
      return DateTime(base.year, base.month, day, 12, 30);
    }

    final foodId = CategoryItem.defaultIdFor(uid, 'food');
    final transportId = CategoryItem.defaultIdFor(uid, 'transport');
    final studyId = CategoryItem.defaultIdFor(uid, 'study');
    final billsId = CategoryItem.defaultIdFor(uid, 'bills');
    final shoppingId = CategoryItem.defaultIdFor(uid, 'shopping');
    final allowanceId = CategoryItem.defaultIdFor(uid, 'allowance');
    final otherId = CategoryItem.defaultIdFor(uid, 'other');

    final ts = _nowProvider().millisecondsSinceEpoch;

    final demoTransactions = <TransactionItem>[
      // Current selected month (10 realistic UPM / Malaysian student entries)
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.income,
        amount: 1100.00,
        categoryId: allowanceId,
        date: monthDate(0, 1),
        note: 'PTPTN & Monthly Allowance',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.income,
        amount: 220.00,
        categoryId: allowanceId,
        date: monthDate(0, 10),
        note: 'Part-time Lab Assistant Stipend',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 9.50,
        categoryId: foodId,
        date: monthDate(0, maxDay),
        note: 'Nasi lemak & Teh Ais',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 40.00,
        categoryId: transportId,
        date: monthDate(0, (maxDay - 1).clamp(1, 28)),
        note: "Touch 'n Go MRT Reload",
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 11.90,
        categoryId: foodId,
        date: monthDate(0, (maxDay - 2).clamp(1, 28)),
        note: 'Cafe Latte @ Kafe UPM',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 14.50,
        categoryId: studyId,
        date: monthDate(0, (maxDay - 3).clamp(1, 28)),
        note: 'Printing & Binding Lab Report',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 35.00,
        categoryId: billsId,
        date: monthDate(0, 5),
        note: 'Prepaid Mobile Data Plan',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 86.40,
        categoryId: shoppingId,
        date: monthDate(0, 8),
        note: 'Econsave Groceries & Toiletries',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 145.00,
        categoryId: foodId,
        date: monthDate(0, 12),
        note: 'Weekly Campus Cafeteria Meals',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 68.00,
        categoryId: studyId,
        date: monthDate(0, 14),
        note: 'Flutter Reference Book & Stationery',
        updatedAt: ts,
      ),
      // 1 month ago (3 entries for 6-month trend)
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.income,
        amount: 1100.00,
        categoryId: allowanceId,
        date: monthDate(-1, 2),
        note: 'PTPTN & Monthly Allowance',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 310.00,
        categoryId: foodId,
        date: monthDate(-1, 15),
        note: 'Monthly Food & Mamak Meals',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 165.00,
        categoryId: billsId,
        date: monthDate(-1, 20),
        note: 'Hostel Internet & Utilities Split',
        updatedAt: ts,
      ),
      // 2 months ago (3 entries for 6-month trend)
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.income,
        amount: 1250.00,
        categoryId: allowanceId,
        date: monthDate(-2, 3),
        note: 'Monthly Allowance & Club Honorarium',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 295.00,
        categoryId: foodId,
        date: monthDate(-2, 16),
        note: 'Campus Cafeteria & Cafe Latte',
        updatedAt: ts,
      ),
      TransactionItem(
        id: _uuid.v4(),
        uid: uid,
        type: TransactionType.expense,
        amount: 120.00,
        categoryId: otherId,
        date: monthDate(-2, 22),
        note: 'Student Society Shirt & Event Fee',
        updatedAt: ts,
      ),
    ];

    for (final tx in demoTransactions) {
      await _repository.upsertTransaction(tx);
    }

    // 2 budgets for the active month (Overall + Food)
    await _repository.upsertBudget(
      BudgetItem(
        id: _uuid.v4(),
        uid: uid,
        categoryId: null,
        month: _selectedMonth,
        limitAmount: 500.00,
        updatedAt: ts,
      ),
    );
    await _repository.upsertBudget(
      BudgetItem(
        id: _uuid.v4(),
        uid: uid,
        categoryId: foodId,
        month: _selectedMonth,
        limitAmount: 200.00,
        updatedAt: ts,
      ),
    );

    // 1 student savings goal
    await _repository.upsertSavingsGoal(
      SavingsGoal(
        id: _uuid.v4(),
        uid: uid,
        title: 'Final Year Laptop Fund',
        targetAmount: 1800.00,
        currentAmount: 540.00,
        deadline: DateTime(anchor.year, anchor.month + 4, 15),
        updatedAt: ts,
      ),
    );

    await refreshAll();
    _onDataMutated?.call();
  }

  Future<void> clearAllUserData() async {
    final uid = _requireUid();

    final currentTransactions = await _repository.getTransactions(uid);
    for (final tx in currentTransactions) {
      await _repository.deleteTransaction(uid: uid, transactionId: tx.id);
    }

    final currentBudgets = await _repository.getBudgets(uid);
    for (final b in currentBudgets) {
      await _repository.deleteBudget(uid: uid, budgetId: b.id);
    }

    final currentGoals = await _repository.getSavingsGoals(uid);
    for (final g in currentGoals) {
      await _repository.deleteSavingsGoal(uid: uid, goalId: g.id);
    }

    final currentRecurring = await _repository.getRecurringRules(uid);
    for (final r in currentRecurring) {
      await _repository.deleteRecurringRule(uid: uid, ruleId: r.id);
    }

    final currentCategories = await _repository.getCategories(uid);
    for (final c in currentCategories) {
      if (c.isCustom) {
        await _repository.deleteCustomCategory(uid: uid, categoryId: c.id);
      }
    }

    await _repository.seedDefaultCategories(uid);
    clearHistoryFilters();
    await refreshAll();
    _onDataMutated?.call();
  }

  // ---------------------------------------------------------------------------
  // Internal Helpers
  // ---------------------------------------------------------------------------

  String _requireUid() {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) {
      throw StateError('No active user bound to FinanceViewModel.');
    }
    return uid;
  }

  Map<String, double> _totalsByCategory(TransactionType type) {
    final senTotals = <String, int>{};
    for (final tx in _transactions) {
      if (tx.monthKey != _selectedMonth || tx.type != type) continue;
      senTotals[tx.categoryId] =
          (senTotals[tx.categoryId] ?? 0) + (tx.amount * 100).round();
    }

    final entries = senTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return {
      for (final e in entries) e.key: e.value / 100.0,
    };
  }
}
