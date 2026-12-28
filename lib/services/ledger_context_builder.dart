import 'dart:convert';

import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/savings_goal.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';

/// Compact PII-free financial summary passed to Gemini 3.5 Flash Lite and the local
/// offline Q&A responder.
class LedgerSummaryContext {
  final String selectedMonth;
  final String currencyCode;
  final double totalIncome;
  final double totalExpense;
  final double netBalance;
  final double dailyAverageExpense;
  final int savingsRatePercent;
  final int transactionCount;
  final List<({String name, double amount, int sharePercent})> categoryExpenses;
  final List<({String scope, double spent, double limit, int percent})> budgets;
  final List<({String title, double saved, double target, String deadline})>
      goals;
  final List<({String date, String category, String note, double amount})>
      topExpenses;
  final List<({String monthKey, double income, double expense})> sixMonthTrend;

  const LedgerSummaryContext({
    required this.selectedMonth,
    required this.currencyCode,
    required this.totalIncome,
    required this.totalExpense,
    required this.netBalance,
    required this.dailyAverageExpense,
    required this.savingsRatePercent,
    required this.transactionCount,
    required this.categoryExpenses,
    required this.budgets,
    required this.goals,
    required this.topExpenses,
    required this.sixMonthTrend,
  });

  /// Serializes exact rounded financial metrics into a compact JSON string
  /// containing zero PII (no email, UID, or raw file paths).
  String toPromptJson() {
    double r2(double v) => (v * 100).round() / 100.0;
    final payload = <String, dynamic>{
      'month': selectedMonth,
      'currency': currencyCode,
      'transactionCount': transactionCount,
      'totalIncome': r2(totalIncome),
      'totalExpense': r2(totalExpense),
      'netBalance': r2(netBalance),
      'dailyAverageExpense': r2(dailyAverageExpense),
      'savingsRatePercent': savingsRatePercent,
      'categoryExpenses': [
        for (final c in categoryExpenses)
          {
            'category': c.name,
            'amount': r2(c.amount),
            'sharePercent': c.sharePercent,
          },
      ],
      'budgets': [
        for (final b in budgets)
          {
            'scope': b.scope,
            'spent': r2(b.spent),
            'limit': r2(b.limit),
            'percentUsed': b.percent,
          },
      ],
      'savingsGoals': [
        for (final g in goals)
          {
            'title': g.title,
            'saved': r2(g.saved),
            'target': r2(g.target),
            'deadline': g.deadline,
          },
      ],
      'topExpenses': [
        for (final t in topExpenses)
          {
            'date': t.date,
            'category': t.category,
            'note': t.note,
            'amount': r2(t.amount),
          },
      ],
      'sixMonthTrend': [
        for (final m in sixMonthTrend)
          {
            'month': m.monthKey,
            'income': r2(m.income),
            'expense': r2(m.expense),
          },
      ],
    };
    return jsonEncode(payload);
  }
}

/// Builds exact sen-computed [LedgerSummaryContext] snapshots and provides a
/// deterministic EN/ZH offline smart Q&A fallback.
class LedgerContextBuilder {
  const LedgerContextBuilder._();

  static LedgerSummaryContext fromFinanceViewModel(
    FinanceViewModel vm, {
    required String currencyCode,
  }) {
    return fromRaw(
      selectedMonth: vm.selectedMonth,
      currencyCode: currencyCode,
      transactions: vm.transactions,
      categories: vm.categories,
      budgets: vm.budgets,
      goals: vm.savingsGoals,
      dailyAverageExpense: vm.dailyAverageExpense,
      sixMonthTrend: [
        for (final pt in vm.sixMonthTrend)
          (monthKey: pt.monthKey, income: pt.income, expense: pt.expense),
      ],
    );
  }

  static LedgerSummaryContext fromRaw({
    required String selectedMonth,
    required String currencyCode,
    required List<TransactionItem> transactions,
    required List<CategoryItem> categories,
    required List<BudgetItem> budgets,
    required List<SavingsGoal> goals,
    double? dailyAverageExpense,
    List<({String monthKey, double income, double expense})>? sixMonthTrend,
    DateTime? now,
  }) {
    final categoryById = {for (final c in categories) c.id: c};
    final monthTxs =
        transactions.where((t) => t.monthKey == selectedMonth).toList();

    int incomeSen = 0;
    int expenseSen = 0;
    final categorySen = <String, int>{};
    final expenseRows = <TransactionItem>[];

    for (final tx in monthTxs) {
      final sen = (tx.amount * 100).round();
      if (tx.type == TransactionType.income) {
        incomeSen += sen;
      } else {
        expenseSen += sen;
        categorySen[tx.categoryId] = (categorySen[tx.categoryId] ?? 0) + sen;
        expenseRows.add(tx);
      }
    }

    final sortedCats = categorySen.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categoryExpenses = [
      for (final e in sortedCats)
        (
          name: categoryById[e.key]?.name ?? 'Other',
          amount: e.value / 100.0,
          sharePercent: expenseSen > 0 ? ((e.value / expenseSen) * 100).round() : 0,
        ),
    ];

    expenseRows.sort((a, b) => b.amount.compareTo(a.amount));
    final topExpenses = [
      for (final tx in expenseRows.take(5))
        (
          date:
              '${tx.date.year.toString().padLeft(4, '0')}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}',
          category: categoryById[tx.categoryId]?.name ?? 'Other',
          note: tx.note.trim(),
          amount: tx.amount,
        ),
    ];

    final budgetSummaries = <({String scope, double spent, double limit, int percent})>[];
    for (final b in budgets.where((b) => b.month == selectedMonth)) {
      int spentSen = 0;
      for (final tx in expenseRows) {
        if (b.isOverall || tx.categoryId == b.categoryId) {
          spentSen += (tx.amount * 100).round();
        }
      }
      final limitSen = (b.limitAmount * 100).round();
      final pct = limitSen > 0 ? ((spentSen / limitSen) * 100).round() : 0;
      final scope = b.isOverall
          ? 'Overall'
          : (categoryById[b.categoryId]?.name ?? 'Category');
      budgetSummaries.add((
        scope: scope,
        spent: spentSen / 100.0,
        limit: limitSen / 100.0,
        percent: pct,
      ));
    }

    final goalSummaries = [
      for (final g in goals)
        (
          title: g.title,
          saved: g.currentAmount,
          target: g.targetAmount,
          deadline:
              '${g.deadline.year.toString().padLeft(4, '0')}-${g.deadline.month.toString().padLeft(2, '0')}-${g.deadline.day.toString().padLeft(2, '0')}',
        ),
    ];

    final double computedDailyAvg;
    if (dailyAverageExpense != null) {
      computedDailyAvg = dailyAverageExpense;
    } else if (expenseSen <= 0) {
      computedDailyAvg = 0.0;
    } else {
      final parsed = SpendWiseFormatters.parseMonthKey(selectedMonth);
      final daysInMonth =
          parsed != null ? DateTime(parsed.year, parsed.month + 1, 0).day : 30;
      final refNow = now ?? DateTime.now();
      final currentKey = SpendWiseFormatters.formatMonthKey(refNow);
      final divisor =
          selectedMonth == currentKey ? refNow.day.clamp(1, daysInMonth) : daysInMonth;
      computedDailyAvg = (expenseSen / 100.0) / divisor;
    }

    final savingsRate =
        incomeSen > 0 ? (((incomeSen - expenseSen) / incomeSen) * 100).round() : 0;

    return LedgerSummaryContext(
      selectedMonth: selectedMonth,
      currencyCode: currencyCode.toUpperCase(),
      totalIncome: incomeSen / 100.0,
      totalExpense: expenseSen / 100.0,
      netBalance: (incomeSen - expenseSen) / 100.0,
      dailyAverageExpense: computedDailyAvg,
      savingsRatePercent: savingsRate,
      transactionCount: monthTxs.length,
      categoryExpenses: categoryExpenses,
      budgets: budgetSummaries,
      goals: goalSummaries,
      topExpenses: topExpenses,
      sixMonthTrend: sixMonthTrend ?? const [],
    );
  }

  /// Answers common student finance questions accurately without network access.
  static String answerOffline({
    required String question,
    required LedgerSummaryContext context,
    required String languageCode,
  }) {
    final isZh = languageCode.toLowerCase().startsWith('zh');
    final q = question.toLowerCase();
    String fmt(double amount) =>
        SpendWiseFormatters.formatMoney(amount, currencyCode: context.currencyCode);
    String catLabel(String name) =>
        CategoryItem.localizedDefaultName(name, isZh ? 'zh' : 'en');
    final monthLabel = SpendWiseFormatters.formatMonthLabel(
      context.selectedMonth,
      localeCode: isZh ? 'zh' : 'en',
    );

    if (context.transactionCount == 0 && context.budgets.isEmpty) {
      return isZh
          ? '$monthLabel目前还没有账单记录。先去“记账”添加几笔收入或支出，我就能帮你精准分析消费结构、预算剩余和储蓄建议！'
          : 'You have no transactions logged for $monthLabel yet. Add a few expenses or income entries first, and I will break down your spending, remaining budget, and savings tips!';
    }

    final asksBudget = q.contains('budget') ||
        q.contains('left') ||
        q.contains('remain') ||
        q.contains('预算') ||
        q.contains('剩') ||
        q.contains('还能花') ||
        q.contains('超支');

    final asksTop = q.contains('top') ||
        q.contains('most') ||
        q.contains('biggest') ||
        q.contains('largest') ||
        q.contains('category') ||
        q.contains('最大') ||
        q.contains('最多') ||
        q.contains('分类') ||
        q.contains('花在哪');

    final asksSavings = q.contains('save') ||
        q.contains('saving') ||
        q.contains('goal') ||
        q.contains('rate') ||
        q.contains('储蓄') ||
        q.contains('存钱') ||
        q.contains('结余') ||
        q.contains('目标');

    final asksSpend = q.contains('spend') ||
        q.contains('spent') ||
        q.contains('expense') ||
        q.contains('total') ||
        q.contains('daily') ||
        q.contains('多少') ||
        q.contains('花了') ||
        q.contains('支出') ||
        q.contains('日均');

    if (asksBudget) {
      if (context.budgets.isEmpty) {
        return isZh
            ? '$monthLabel暂未设置预算上限。本月已支出 ${fmt(context.totalExpense)}，日均 ${fmt(context.dailyAverageExpense)}。建议在“预算”页设置月度总预算，系统会自动提醒剩余额度。'
            : 'No budgets are set for $monthLabel yet. You have spent ${fmt(context.totalExpense)} so far (${fmt(context.dailyAverageExpense)}/day). Set a monthly budget in the Budgets tab to track remaining allowance.';
      }
      final lines = <String>[
        isZh ? '$monthLabel预算使用情况：' : 'Budget status for $monthLabel:',
      ];
      for (final b in context.budgets) {
        final diff = b.limit - b.spent;
        if (isZh) {
          final status = diff >= 0 ? '剩余 ${fmt(diff)}' : '超出 ${fmt(-diff)}';
          final scope = b.scope == 'Overall' ? '月度总预算' : catLabel(b.scope);
          lines.add('• $scope：已用 ${fmt(b.spent)} / ${fmt(b.limit)}（${b.percent}%），$status');
        } else {
          final status =
              diff >= 0 ? '${fmt(diff)} remaining' : 'over by ${fmt(-diff)}';
          lines.add(
            '• ${b.scope}: ${fmt(b.spent)} / ${fmt(b.limit)} (${b.percent}%) — $status',
          );
        }
      }
      return lines.join('\n');
    }

    if (asksTop) {
      if (context.categoryExpenses.isEmpty) {
        return isZh
            ? '$monthLabel暂无支出分类数据。'
            : 'No expense categories recorded in $monthLabel yet.';
      }
      final top = context.categoryExpenses.first;
      final topName = catLabel(top.name);
      final lines = <String>[
        isZh
            ? '$monthLabel支出最多的分类是「$topName」，共 ${fmt(top.amount)}（占总支出 ${top.sharePercent}%）。'
            : 'Your top expense category in $monthLabel is ${top.name} at ${fmt(top.amount)} (${top.sharePercent}% of total spending).',
      ];
      if (context.topExpenses.isNotEmpty) {
        lines.add(isZh ? '\n单笔最大支出：' : '\nBiggest individual expenses:');
        for (final tx in context.topExpenses.take(3)) {
          final label = tx.note.isNotEmpty ? tx.note : catLabel(tx.category);
          lines.add('• ${tx.date} $label：${fmt(tx.amount)}');
        }
      }
      return lines.join('\n');
    }

    if (asksSavings) {
      final lines = <String>[
        isZh
            ? '$monthLabel总收入 ${fmt(context.totalIncome)}，总支出 ${fmt(context.totalExpense)}，净结余 ${fmt(context.netBalance)}，结余率 ${context.savingsRatePercent}%。'
            : 'In $monthLabel, income is ${fmt(context.totalIncome)}, expenses are ${fmt(context.totalExpense)}, net balance is ${fmt(context.netBalance)}, and savings rate is ${context.savingsRatePercent}%.',
      ];
      if (context.goals.isNotEmpty) {
        lines.add(isZh ? '\n储蓄目标进度：' : '\nSavings goals progress:');
        for (final g in context.goals) {
          final pct = g.target > 0 ? ((g.saved / g.target) * 100).round() : 0;
          lines.add(
            isZh
                ? '• ${g.title}：已存 ${fmt(g.saved)} / ${fmt(g.target)}（$pct%，截止 ${g.deadline}）'
                : '• ${g.title}: ${fmt(g.saved)} / ${fmt(g.target)} ($pct%, due ${g.deadline})',
          );
        }
      }
      if (context.categoryExpenses.isNotEmpty) {
        final top = context.categoryExpenses.first;
        final topName = catLabel(top.name);
        lines.add(
          isZh
              ? '\n省钱建议：尝试将「$topName」支出减少 15%，本月大约可多存下 ${fmt(top.amount * 0.15)}。'
              : '\nTip: Trimming ${top.name} spending by 15% could save about ${fmt(top.amount * 0.15)} this month.',
        );
      }
      return lines.join('\n');
    }

    if (asksSpend) {
      final topPart = context.categoryExpenses.isNotEmpty
          ? (isZh
              ? '最大支出分类是「${catLabel(context.categoryExpenses.first.name)}」（${fmt(context.categoryExpenses.first.amount)}，${context.categoryExpenses.first.sharePercent}%）。'
              : 'Top category is ${context.categoryExpenses.first.name} (${fmt(context.categoryExpenses.first.amount)}, ${context.categoryExpenses.first.sharePercent}%).')
          : '';
      return isZh
          ? '$monthLabel共记录 ${context.transactionCount} 笔账单：\n• 总支出：${fmt(context.totalExpense)}\n• 日均支出：${fmt(context.dailyAverageExpense)}\n• 总收入：${fmt(context.totalIncome)}\n• 净结余：${fmt(context.netBalance)}\n$topPart'
          : '$monthLabel summary (${context.transactionCount} entries):\n• Total Expense: ${fmt(context.totalExpense)}\n• Daily Avg: ${fmt(context.dailyAverageExpense)}\n• Total Income: ${fmt(context.totalIncome)}\n• Net Balance: ${fmt(context.netBalance)}\n$topPart';
    }

    // Default holistic overview + actionable student saving tip.
    final tipLine = context.categoryExpenses.isNotEmpty
        ? (isZh
            ? '建议：关注占比最高的「${catLabel(context.categoryExpenses.first.name)}」（${context.categoryExpenses.first.sharePercent}%），适当减少 10% 可多结余 ${fmt(context.categoryExpenses.first.amount * 0.10)}。'
            : 'Tip: Focus on ${context.categoryExpenses.first.name} (${context.categoryExpenses.first.sharePercent}% of spending) — cutting 10% frees up ${fmt(context.categoryExpenses.first.amount * 0.10)}.')
        : (isZh
            ? '继续保持记账习惯，每周复盘一次预算进度。'
            : 'Keep logging consistently and review your budget once a week.');

    return isZh
        ? '$monthLabel财务概览：\n• 收入：${fmt(context.totalIncome)}\n• 支出：${fmt(context.totalExpense)}（日均 ${fmt(context.dailyAverageExpense)}）\n• 结余：${fmt(context.netBalance)}（结余率 ${context.savingsRatePercent}%）\n$tipLine'
        : '$monthLabel snapshot:\n• Income: ${fmt(context.totalIncome)}\n• Expense: ${fmt(context.totalExpense)} (${fmt(context.dailyAverageExpense)}/day)\n• Net Balance: ${fmt(context.netBalance)} (savings rate ${context.savingsRatePercent}%)\n$tipLine';
  }
}
