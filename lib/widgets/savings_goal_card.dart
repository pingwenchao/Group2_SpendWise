import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../models/savings_goal.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';

class SavingsGoalCard extends StatelessWidget {
  const SavingsGoalCard({
    super.key,
    required this.goal,
    required this.onTopUp,
    required this.onEdit,
    required this.onDelete,
  });

  final SavingsGoal goal;
  final VoidCallback onTopUp;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final percent = goal.isCompleted
        ? l10n.goalsReached
        : '${(goal.progress * 100).round().clamp(0, 99)}%';
    final deadline = SpendWiseFormatters.formatShortDate(
      goal.deadline,
      localeCode: localeCode,
    );

    Widget figure(String title, double value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: text.labelMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            Text(
              SpendWiseFormatters.formatMyr(value),
              style: SpendWiseTheme.tabular(
                text.titleSmall!.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Icon(
                    goal.isCompleted
                        ? Icons.emoji_events_rounded
                        : Icons.savings_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    goal.title,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  l10n.goalsDueDate(deadline),
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    child: Text(
                      percent,
                      style: text.labelLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: goal.progress,
              semanticsLabel: '${goal.title} saved',
              semanticsValue: goal.isCompleted ? '100%' : percent,
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
              minHeight: 8,
              backgroundColor: SpendWiseTheme.tonalFill(context),
              stopIndicatorRadius: 0,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 12,
              children: [
                figure(l10n.goalsSavedField, goal.currentAmount),
                figure(l10n.goalsTargetField, goal.targetAmount),
                figure(l10n.goalsRemainingField, goal.remaining),
              ],
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onTopUp,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.goalsTopUpBtn, textAlign: TextAlign.center),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: l10n.commonEdit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: l10n.commonDelete,
                  color: colors.error,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
