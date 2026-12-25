import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';

/// Single weighted factor inside [FinancialHealthReport] (0..25 points).
class HealthFactor {
  final String id;
  final int score;
  final int maxScore;
  final String detailEn;
  final String detailZh;

  const HealthFactor({
    required this.id,
    required this.score,
    required this.maxScore,
    required this.detailEn,
    required this.detailZh,
  });
}

/// Linear month-end expense burn projection computed from exact daily pace.
class MonthEndForecast {
  final double spentSoFar;
  final double dailyBurnRate;
  final double projectedMonthEndExpense;
  final int daysElapsed;
  final int daysRemaining;
  final double? referenceLimit;
  final double? projectedDelta;
  final bool isProjectedOverLimit;

  const MonthEndForecast({
    required this.spentSoFar,
    required this.dailyBurnRate,
    required this.projectedMonthEndExpense,
    required this.daysElapsed,
    required this.daysRemaining,
    required this.referenceLimit,
    required this.projectedDelta,
    required this.isProjectedOverLimit,
  });
}

/// Complete financial health snapshot for a selected month.
class FinancialHealthReport {
  final String monthKey;
  final String currencyCode;
  final int totalScore;
  final String grade;
  final List<HealthFactor> factors;
  final MonthEndForecast forecast;
  final List<String> anomaliesEn;
  final List<String> anomaliesZh;

  const FinancialHealthReport({
    required this.monthKey,
    required this.currencyCode,
    required this.totalScore,
    required this.grade,
    required this.factors,
    required this.forecast,
    required this.anomaliesEn,
    required this.anomaliesZh,
  });
}

/// Deterministic Financial Health Score (0–100), Month-End Burn Forecast, and
/// local spending anomaly detector.
class FinancialHealthService {
  const FinancialHealthService._();

  static FinancialHealthReport evaluateFromViewModel(
    FinanceViewModel vm, {
    required String currencyCode,
    DateTime? now,
  }) {
    return evaluate(
      monthKey: vm.selectedMonth,
      currencyCode: currencyCode,
      allTransactions: vm.transactions,
      categories: vm.categories,
      monthBudgets: vm.budgets,
      goalsCount: vm.savingsGoals.length,
      recurringCount: vm.recurringRules.length,
      now: now ?? DateTime.now(),
    );
  }

  static FinancialHealthReport evaluate({
    required String monthKey,
    required String currencyCode,
    required List<TransactionItem> allTransactions,
    required List<CategoryItem> categories,
    required List<BudgetItem> monthBudgets,
    required int goalsCount,
    required int recurringCount,
    required DateTime now,
  }) {
    final code = currencyCode.toUpperCase();
    String fmt(double amount) =>
        SpendWiseFormatters.formatMoney(amount, currencyCode: code);
    final categoryById = {for (final c in categories) c.id: c};

    final monthTxs = allTransactions.where((t) => t.monthKey == monthKey).toList();
    final monthExpenses =
        monthTxs.where((t) => t.type == TransactionType.expense).toList();

    int incomeSen = 0;
    int expenseSen = 0;
    final categorySen = <String, int>{};
    final activeDays = <int>{};

    for (final tx in monthTxs) {
      activeDays.add(tx.date.day);
      final sen = (tx.amount * 100).round();
      if (tx.type == TransactionType.income) {
        incomeSen += sen;
      } else {
        expenseSen += sen;
        categorySen[tx.categoryId] = (categorySen[tx.categoryId] ?? 0) + sen;
      }
    }

    final totalIncome = incomeSen / 100.0;
    final totalExpense = expenseSen / 100.0;

    // Determine previous month key for MoM spike checks.
    final parsedMonth = SpendWiseFormatters.parseMonthKey(monthKey) ?? now;
    final prevMonthKey = SpendWiseFormatters.formatMonthKey(
      DateTime(parsedMonth.year, parsedMonth.month - 1, 1),
    );
    final prevCategorySen = <String, int>{};
    for (final tx in allTransactions) {
      if (tx.monthKey == prevMonthKey && tx.type == TransactionType.expense) {
        prevCategorySen[tx.categoryId] =
            (prevCategorySen[tx.categoryId] ?? 0) + (tx.amount * 100).round();
      }
    }

    // Month-end burn forecast.
    final daysInMonth =
        DateTime(parsedMonth.year, parsedMonth.month + 1, 0).day;
    final currentMonthKey = SpendWiseFormatters.formatMonthKey(now);
    final daysElapsed = monthKey == currentMonthKey
        ? now.day.clamp(1, daysInMonth)
        : daysInMonth;
    final daysRemaining = (daysInMonth - daysElapsed).clamp(0, daysInMonth);
    final dailyBurn = daysElapsed > 0 ? totalExpense / daysElapsed : 0.0;
    final projected = totalExpense + dailyBurn * daysRemaining;

    BudgetItem? overallBudget;
    for (final b in monthBudgets) {
      if (b.isOverall) {
        overallBudget = b;
        break;
      }
    }
    final double? referenceLimit = overallBudget != null &&
            overallBudget.limitAmount > 0
        ? overallBudget.limitAmount
        : (totalIncome > 0 ? totalIncome : null);
    final double? projectedDelta =
        referenceLimit != null ? referenceLimit - projected : null;
    final bool isProjectedOver =
        projectedDelta != null && projectedDelta < 0;

    // Factor 1: Savings Rate (0..25)
    final int savingsRate = incomeSen > 0
        ? (((incomeSen - expenseSen) / incomeSen) * 100).round()
        : 0;
    final int savingsScore;
    final String savingsEn;
    final String savingsZh;
    if (incomeSen == 0) {
      savingsScore = 12;
      savingsEn = 'Log income to calculate savings rate accurately.';
      savingsZh = '录入收入后可更准确计算结余率。';
    } else if (savingsRate >= 25) {
      savingsScore = 25;
      savingsEn = 'Strong $savingsRate% savings rate.';
      savingsZh = '结余率达 $savingsRate%，储蓄表现优秀。';
    } else if (savingsRate >= 15) {
      savingsScore = 20;
      savingsEn = 'Healthy $savingsRate% savings rate.';
      savingsZh = '结余率 $savingsRate%，保持良好。';
    } else if (savingsRate >= 5) {
      savingsScore = 14;
      savingsEn = 'Modest $savingsRate% savings rate — try trimming non-essentials.';
      savingsZh = '结余率 $savingsRate%，可适当压缩非必要开支。';
    } else if (savingsRate >= 0) {
      savingsScore = 8;
      savingsEn = 'Thin $savingsRate% buffer left this month.';
      savingsZh = '本月结余率仅 $savingsRate%，缓冲空间偏低。';
    } else {
      savingsScore = 2;
      savingsEn = 'Spending exceeds income ($savingsRate% rate).';
      savingsZh = '本月已入不敷出（结余率 $savingsRate%）。';
    }

    // Factor 2: Budget Discipline (0..25)
    int budgetScore;
    String budgetEn;
    String budgetZh;
    if (monthBudgets.isEmpty) {
      budgetScore = 12;
      budgetEn = 'No monthly budget set yet.';
      budgetZh = '暂未设置月度预算上限。';
    } else {
      bool anyOver = false;
      bool anyNear = false;
      for (final b in monthBudgets) {
        if (b.limitAmount <= 0) continue;
        int spentSen = 0;
        for (final tx in monthExpenses) {
          if (b.isOverall || tx.categoryId == b.categoryId) {
            spentSen += (tx.amount * 100).round();
          }
        }
        final ratio = spentSen / (b.limitAmount * 100.0);
        if (ratio >= 1.0) {
          anyOver = true;
        } else if (ratio >= 0.8) {
          anyNear = true;
        }
      }
      if (anyOver) {
        budgetScore = 6;
        budgetEn = 'One or more budgets exceeded 100%.';
        budgetZh = '至少有一项预算已超过 100%。';
      } else if (anyNear) {
        budgetScore = 16;
        budgetEn = 'Some budgets are near limit (80%–99%).';
        budgetZh = '部分预算已接近上限（80%–99%）。';
      } else {
        budgetScore = 25;
        budgetEn = 'All ${monthBudgets.length} budgets remain safely on track.';
        budgetZh = '全部 ${monthBudgets.length} 项预算均处于安全区间。';
      }
    }

    // Factor 3: Month-End Pace (0..25)
    int paceScore;
    String paceEn;
    String paceZh;
    if (referenceLimit == null) {
      paceScore = 15;
      paceEn = 'Projected spend: ${fmt(projected)}. Add a budget or income for pace tracking.';
      paceZh = '预计月末支出 ${fmt(projected)}，建议设置预算或收入以对比节奏。';
    } else {
      final ratio = projected / referenceLimit;
      if (ratio <= 0.85) {
        paceScore = 25;
        paceEn = 'Comfortably under pace (${fmt(projected)} vs ${fmt(referenceLimit)}).';
        paceZh = '支出节奏充裕（预计 ${fmt(projected)} / ${fmt(referenceLimit)}）。';
      } else if (ratio <= 1.0) {
        paceScore = 18;
        paceEn = 'On pace to finish within ${fmt(referenceLimit)}.';
        paceZh = '预计月末可控制在 ${fmt(referenceLimit)} 以内。';
      } else if (ratio <= 1.2) {
        paceScore = 10;
        paceEn = 'Projected to exceed by ${fmt(projected - referenceLimit)}.';
        paceZh = '按当前节奏可能超出 ${fmt(projected - referenceLimit)}。';
      } else {
        paceScore = 4;
        paceEn = 'High burn rate — projected over by ${fmt(projected - referenceLimit)}.';
        paceZh = '消费速度过快，预计超出 ${fmt(projected - referenceLimit)}。';
      }
    }

    // Factor 4: Tracking & Planning Habits (0..25)
    final dayPoints = (activeDays.length * 3).clamp(0, 15);
    final budgetBonus = monthBudgets.isNotEmpty ? 5 : 0;
    final planBonus = (goalsCount > 0 || recurringCount > 0) ? 5 : 0;
    final consistencyScore = (dayPoints + budgetBonus + planBonus).clamp(0, 25);
    final consistencyEn =
        '${activeDays.length} active logging day(s), ${goalsCount > 0 || recurringCount > 0 ? 'goals/bills active' : 'no goals/bills yet'}.';
    final consistencyZh =
        '本月活跃记账 ${activeDays.length} 天，${goalsCount > 0 || recurringCount > 0 ? '已启用目标或周期账单' : '暂未添加目标或周期账单'}。';

    final totalScore =
        (savingsScore + budgetScore + paceScore + consistencyScore)
            .clamp(0, 100);
    final grade = totalScore >= 85
        ? 'A'
        : totalScore >= 70
            ? 'B'
            : totalScore >= 55
                ? 'C'
                : totalScore >= 40
                    ? 'D'
                    : 'F';

    // Deterministic anomaly detection.
    final anomaliesEn = <String>[];
    final anomaliesZh = <String>[];

    if (monthExpenses.length >= 3) {
      final avgTx = totalExpense / monthExpenses.length;
      for (final tx in monthExpenses) {
        if (tx.amount >= 30 && tx.amount >= avgTx * 2.5) {
          final rawCat = categoryById[tx.categoryId]?.name ?? 'Other';
          final labelEn = tx.note.trim().isNotEmpty ? tx.note.trim() : rawCat;
          final labelZh = tx.note.trim().isNotEmpty
              ? tx.note.trim()
              : CategoryItem.localizedDefaultName(rawCat, 'zh');
          anomaliesEn.add(
            'Large outlier expense: $labelEn (${fmt(tx.amount)}, ${(tx.amount / avgTx).toStringAsFixed(1)}x average).',
          );
          anomaliesZh.add(
            '异常大额支出：$labelZh（${fmt(tx.amount)}，约为单笔均值的 ${(tx.amount / avgTx).toStringAsFixed(1)} 倍）。',
          );
          if (anomaliesEn.length >= 3) break;
        }
      }
    }

    for (final entry in categorySen.entries) {
      final cur = entry.value / 100.0;
      final prev = (prevCategorySen[entry.key] ?? 0) / 100.0;
      if (prev > 0 && cur >= 30 && cur >= prev * 1.4) {
        final nameEn = categoryById[entry.key]?.name ?? 'Other';
        final nameZh = CategoryItem.localizedDefaultName(nameEn, 'zh');
        final pct = (((cur - prev) / prev) * 100).round();
        anomaliesEn.add(
          'Category spike in $nameEn: up $pct% vs last month (${fmt(cur)} vs ${fmt(prev)}).',
        );
        anomaliesZh.add(
          '「$nameZh」支出环比上涨 $pct%（${fmt(cur)} 对比上月 ${fmt(prev)}）。',
        );
      }
    }

    if (isProjectedOver && referenceLimit != null) {
      final overBy = projected - referenceLimit;
      anomaliesEn.add(
        'Burn pace alert: projected to finish ${fmt(overBy)} over ${fmt(referenceLimit)}.',
      );
      anomaliesZh.add(
        '消费节奏预警：按当前日均支出，月末预计超出 ${fmt(overBy)}（参考上限 ${fmt(referenceLimit)}）。',
      );
    }

    return FinancialHealthReport(
      monthKey: monthKey,
      currencyCode: code,
      totalScore: totalScore,
      grade: grade,
      factors: [
        HealthFactor(
          id: 'savings',
          score: savingsScore,
          maxScore: 25,
          detailEn: savingsEn,
          detailZh: savingsZh,
        ),
        HealthFactor(
          id: 'budget',
          score: budgetScore,
          maxScore: 25,
          detailEn: budgetEn,
          detailZh: budgetZh,
        ),
        HealthFactor(
          id: 'pace',
          score: paceScore,
          maxScore: 25,
          detailEn: paceEn,
          detailZh: paceZh,
        ),
        HealthFactor(
          id: 'consistency',
          score: consistencyScore,
          maxScore: 25,
          detailEn: consistencyEn,
          detailZh: consistencyZh,
        ),
      ],
      forecast: MonthEndForecast(
        spentSoFar: totalExpense,
        dailyBurnRate: dailyBurn,
        projectedMonthEndExpense: projected,
        daysElapsed: daysElapsed,
        daysRemaining: daysRemaining,
        referenceLimit: referenceLimit,
        projectedDelta: projectedDelta,
        isProjectedOverLimit: isProjectedOver,
      ),
      anomaliesEn: anomaliesEn,
      anomaliesZh: anomaliesZh,
    );
  }
}
