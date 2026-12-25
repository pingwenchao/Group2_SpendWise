import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';

class BudgetEvaluation {
  const BudgetEvaluation({
    required this.budget,
    required this.label,
    required this.spent,
    required this.ratio,
    required this.percentage,
    required this.remaining,
    required this.status,
  });

  final BudgetItem budget;
  final String label;
  final double spent;
  final double ratio;
  final int percentage;
  final double remaining;
  final SpendWiseStatus status;

  double get clampedProgress => ratio.clamp(0.0, 1.0);
  bool get isAlert => status != SpendWiseStatus.onTrack;
}

abstract final class BudgetAlertService {
  static SpendWiseStatus classify(double spent, double limitAmount) {
    if (limitAmount <= 0) return SpendWiseStatus.onTrack;
    if (spent >= limitAmount) return SpendWiseStatus.overBudget;
    if (spent / limitAmount >= 0.8) return SpendWiseStatus.nearLimit;
    return SpendWiseStatus.onTrack;
  }

  static List<BudgetEvaluation> evaluateAll({
    required List<BudgetItem> budgets,
    required List<TransactionItem> monthTransactions,
    required Map<String, CategoryItem> categoryById,
  }) {
    // Add in sen so repeated fractional amounts hit the exact threshold.
    final totals = <(String, String, String?), int>{};
    for (final tx in monthTransactions) {
      if (tx.isDeleted || tx.type != TransactionType.expense) continue;
      final sen = (tx.amount * 100).round();
      for (final category in [null, tx.categoryId]) {
        final key = (tx.uid, tx.monthKey, category);
        totals[key] = (totals[key] ?? 0) + sen;
      }
    }

    final result = <BudgetEvaluation>[];
    for (final budget in budgets) {
      if (budget.isDeleted) continue;
      final category = budget.isOverall ? null : budget.categoryId;
      final spent = totals[(budget.uid, budget.month, category)] ?? 0;
      final limit = (budget.limitAmount * 100).round();
      result.add(
        BudgetEvaluation(
          budget: budget,
          label: budget.isOverall
              ? 'Overall Monthly Budget'
              : categoryById[category]?.name ?? 'Other',
          spent: spent / 100,
          ratio: limit > 0 ? spent / limit : 0,
          // Never show 80% or 100% before the corresponding alert.
          percentage: limit > 0 ? spent * 100 ~/ limit : 0,
          remaining: (limit - spent) / 100,
          status: classify(spent.toDouble(), limit.toDouble()),
        ),
      );
    }
    result.sort((a, b) {
      if (a.budget.isOverall != b.budget.isOverall) {
        return a.budget.isOverall ? -1 : 1;
      }
      return b.ratio.compareTo(a.ratio);
    });
    return result;
  }

  static List<BudgetEvaluation> detectNewlyCrossedAlerts({
    required List<BudgetEvaluation> before,
    required List<BudgetEvaluation> after,
  }) {
    (String, String, String) key(BudgetItem b) => (b.uid, b.month, b.id);
    final previous = {for (final e in before) key(e.budget): e.status};
    return after.where((e) {
      final from = previous[key(e.budget)];
      return (from == SpendWiseStatus.onTrack && e.isAlert) ||
          (from == SpendWiseStatus.nearLimit &&
              e.status == SpendWiseStatus.overBudget);
    }).toList();
  }

  /// Call after a successful save and refresh, while the route is mounted.
  /// Combine simultaneous overall and category warnings in a single dialog.
  static Future<void> showNewlyCrossedAlerts({
    required BuildContext context,
    required bool isPro,
    required List<BudgetEvaluation> before,
    required List<BudgetEvaluation> after,
  }) async {
    if (!isPro || !context.mounted) return;
    final alerts = detectNewlyCrossedAlerts(before: before, after: after);
    if (alerts.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final l10n = Localizations.of<AppLocalizations>(
          dialogContext,
          AppLocalizations,
        );
        final lang = Localizations.localeOf(dialogContext).languageCode;
        return AlertDialog(
          scrollable: true,
          title: Text(l10n?.alertDialogTitle ?? 'Budget alert'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in alerts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(e.status.icon, color: e.status.color(dialogContext)),
                  title: Text(
                    e.budget.isOverall && l10n != null
                        ? l10n.budgetsOverallTitle
                        : CategoryItem.localizedDefaultName(e.label, lang),
                  ),
                  subtitle: Text(
                    l10n != null
                        ? l10n.alertDialogLine(
                            e.status.localizedLabel(l10n),
                            e.percentage,
                            SpendWiseFormatters.formatMoney(e.spent),
                            SpendWiseFormatters.formatMoney(e.budget.limitAmount),
                          )
                        : '${e.status.label} · ${e.percentage}% used\n'
                            '${SpendWiseFormatters.formatMoney(e.spent)} of '
                            '${SpendWiseFormatters.formatMoney(e.budget.limitAmount)}',
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n?.commonGotIt ?? 'Got it'),
            ),
          ],
        );
      },
    );
  }
}
