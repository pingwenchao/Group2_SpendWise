import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/savings_goal.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import 'manage_categories_screen.dart';

/// Builder hook so `lib/app.dart` can plug in the shared Pro `SavingsGoalCard`
/// while keeping this branch cleanly standalone-compilable.
typedef SavingsGoalCardBuilder = Widget Function(
  BuildContext context,
  SavingsGoal goal,
  VoidCallback onTopUp,
  VoidCallback onEdit,
  VoidCallback onDelete,
);

/// Monthly overall & per-category budgets screen plus SpendWise Pro Savings Goals.
class BudgetsGoalsScreen extends StatelessWidget {
  final bool isPro;
  final VoidCallback? onOpenProUpgrade;
  final SavingsGoalCardBuilder? goalCardBuilder;

  const BudgetsGoalsScreen({
    super.key,
    this.isPro = false,
    this.onOpenProUpgrade,
    this.goalCardBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    final overall = vm.overallBudget;
    final categoryBudgets = vm.categoryBudgets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets & Goals'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ManageCategoriesScreen(),
                ),
              );
            },
            icon: const Icon(Icons.category_rounded, size: 18),
            label: const Text('Categories'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Month Switcher
                  _MonthSwitcherCard(
                    monthLabel:
                        SpendWiseFormatters.formatMonthLabel(vm.selectedMonth),
                    onPrevious: vm.previousMonth,
                    onNext: vm.nextMonth,
                  ),
                  const SizedBox(height: 16),

                  // 2. Overall Monthly Budget Card
                  _OverallBudgetCard(
                    budget: overall,
                    spent: overall != null
                        ? vm.spentForBudget(overall)
                        : vm.totalExpense,
                    status: overall != null
                        ? vm.statusForBudget(overall)
                        : SpendWiseStatus.onTrack,
                    percent: overall != null ? vm.percentForBudget(overall) : 0,
                    onSetOrEdit: () => _openBudgetDialog(
                      context,
                      vm,
                      existing: overall,
                      forceOverall: overall == null,
                    ),
                    onDelete: overall != null
                        ? () => _confirmDeleteBudget(
                              context,
                              vm,
                              overall,
                              'Overall Monthly Budget',
                            )
                        : null,
                  ),
                  const SizedBox(height: 18),

                  // 3. Per-Category Budgets Section
                  SectionHeader(
                    title: 'Category Budgets',
                    actionLabel: '+ Add',
                    onAction: () => _openBudgetDialog(context, vm),
                  ),
                  if (categoryBudgets.isEmpty)
                    EmptyStateCard(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No category limits yet',
                      subtitle:
                          'Set limits on categories like Food or Shopping to '
                          'track your allowance comfortably.',
                      actionLabel: 'Add Category Budget',
                      onAction: () => _openBudgetDialog(context, vm),
                    )
                  else
                    Column(
                      children: [
                        for (final b in categoryBudgets) ...[
                          _CategoryBudgetCard(
                            budget: b,
                            category: b.categoryId != null
                                ? vm.categoryById[b.categoryId!]
                                : null,
                            spent: vm.spentForBudget(b),
                            ratio: vm.ratioForBudget(b),
                            percent: vm.percentForBudget(b),
                            status: vm.statusForBudget(b),
                            onEdit: () =>
                                _openBudgetDialog(context, vm, existing: b),
                            onDelete: () => _confirmDeleteBudget(
                              context,
                              vm,
                              b,
                              vm.categoryById[b.categoryId]?.name ?? 'Category',
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  const SizedBox(height: 18),

                  // 4. Savings Goals (Pro) Section
                  SectionHeader(
                    title: 'Savings Goals (Pro)',
                    actionLabel: isPro ? '+ New Goal' : null,
                    onAction: isPro ? () => _openGoalDialog(context, vm) : null,
                  ),
                  if (!isPro)
                    _ProGoalsPromoCard(onExplorePro: onOpenProUpgrade)
                  else if (vm.savingsGoals.isEmpty)
                    EmptyStateCard(
                      icon: Icons.savings_rounded,
                      title: 'No savings goals yet',
                      subtitle:
                          'Plan ahead for semester fees, textbooks, or a new '
                          'laptop with progress milestones.',
                      actionLabel: 'Create Savings Goal',
                      onAction: () => _openGoalDialog(context, vm),
                    )
                  else
                    Column(
                      children: [
                        for (final goal in vm.savingsGoals) ...[
                          goalCardBuilder != null
                              ? goalCardBuilder!(
                                  context,
                                  goal,
                                  () => _openTopUpDialog(context, vm, goal),
                                  () => _openGoalDialog(
                                    context,
                                    vm,
                                    existing: goal,
                                  ),
                                  () => _confirmDeleteGoal(context, vm, goal),
                                )
                              : _FallbackSavingsGoalCard(
                                  goal: goal,
                                  onTopUp: () =>
                                      _openTopUpDialog(context, vm, goal),
                                  onEdit: () => _openGoalDialog(
                                    context,
                                    vm,
                                    existing: goal,
                                  ),
                                  onDelete: () =>
                                      _confirmDeleteGoal(context, vm, goal),
                                ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openBudgetDialog(
    BuildContext context,
    FinanceViewModel vm, {
    BudgetItem? existing,
    bool forceOverall = false,
  }) async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: existing != null ? existing.limitAmount.toStringAsFixed(2) : '',
    );

    String? selectedCategoryId = forceOverall
        ? null
        : existing != null
            ? (existing.isOverall ? null : existing.categoryId)
            : (vm.categories.isNotEmpty ? vm.categories.first.id : null);

    final result = await showDialog<({String? categoryId, double limit})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              scrollable: true,
              title: Text(existing == null ? 'Set Monthly Budget' : 'Edit Budget'),
              content: SizedBox(
                width: 340,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Month: ${SpendWiseFormatters.formatMonthLabel(vm.selectedMonth)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue: selectedCategoryId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Budget Scope',
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              'Overall Monthly Budget',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          for (final cat in vm.categories)
                            DropdownMenuItem<String?>(
                              value: cat.id,
                              child: Row(
                                children: [
                                  Icon(cat.icon, size: 18, color: cat.color),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      cat.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: existing != null
                            ? null
                            : (val) =>
                                setModalState(() => selectedCategoryId = val),
                      ),
                      if (existing == null) ...[
                        Builder(
                          builder: (context) {
                            BudgetItem? dup;
                            for (final b in vm.budgets) {
                              final matches = selectedCategoryId == null
                                  ? b.isOverall
                                  : (!b.isOverall &&
                                      b.categoryId == selectedCategoryId);
                              if (matches) {
                                dup = b;
                                break;
                              }
                            }
                            if (dup == null) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Existing limit: ${SpendWiseFormatters.formatMyr(dup.limitAmount)} — saving will update it.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Monthly Limit (RM)',
                          prefixText: 'RM ',
                          hintText: 'e.g. 500.00',
                        ),
                        validator: (raw) {
                          final val = double.tryParse((raw ?? '').trim());
                          if (val == null || val <= 0) {
                            return 'Enter a limit greater than RM 0.';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() != true) return;
                    Navigator.of(dialogContext).pop((
                      categoryId: selectedCategoryId,
                      limit: double.parse(amountController.text.trim()),
                    ));
                  },
                  child: const Text('Save Budget'),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
    if (result == null) return;

    await vm.saveBudget(
      id: existing?.id,
      categoryId: result.categoryId,
      limitAmount: result.limit,
    );
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Budget saved.')));
  }

  Future<void> _confirmDeleteBudget(
    BuildContext context,
    FinanceViewModel vm,
    BudgetItem budget,
    String label,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Remove budget?'),
          content: Text('Remove the $label limit for this month?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await vm.deleteBudget(budget.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label removed.')));
  }

  Future<void> _openGoalDialog(
    BuildContext context,
    FinanceViewModel vm, {
    SavingsGoal? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: existing?.title ?? '');
    final targetController = TextEditingController(
      text: existing != null ? existing.targetAmount.toStringAsFixed(2) : '',
    );
    final currentController = TextEditingController(
      text: existing != null ? existing.currentAmount.toStringAsFixed(2) : '0.00',
    );
    DateTime deadline =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 90));

    final result = await showDialog<
        ({String title, double target, double? current, DateTime deadline})>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              scrollable: true,
              title: Text(
                existing == null ? 'New Savings Goal' : 'Edit Savings Goal',
              ),
              content: SizedBox(
                width: 340,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: titleController,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 48,
                        decoration: const InputDecoration(
                          labelText: 'Goal title',
                          hintText: 'e.g. Semester Fees, New Laptop',
                          counterText: '',
                        ),
                        validator: (raw) {
                          if ((raw ?? '').trim().isEmpty) {
                            return 'Please enter a goal title.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: targetController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Target Amount (RM)',
                          prefixText: 'RM ',
                        ),
                        validator: (raw) {
                          final val = double.tryParse((raw ?? '').trim());
                          if (val == null || val <= 0) {
                            return 'Enter a target greater than RM 0.';
                          }
                          return null;
                        },
                      ),
                      if (existing != null) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: currentController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Current Saved (RM)',
                            prefixText: 'RM ',
                          ),
                          validator: (raw) {
                            final val = double.tryParse((raw ?? '').trim());
                            if (val == null || val < 0) {
                              return 'Enter RM 0.00 or greater.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: deadline.isBefore(now)
                                ? now
                                : deadline,
                            firstDate: now,
                            lastDate: DateTime(now.year + 10),
                          );
                          if (picked != null) {
                            setModalState(() => deadline = picked);
                          }
                        },
                        icon: const Icon(Icons.event_rounded, size: 18),
                        label: Text(
                          'Deadline: ${SpendWiseFormatters.formatShortDate(deadline)}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() != true) return;
                    Navigator.of(dialogContext).pop((
                      title: titleController.text.trim(),
                      target: double.parse(targetController.text.trim()),
                      current: existing != null
                          ? double.parse(currentController.text.trim())
                          : null,
                      deadline: deadline,
                    ));
                  },
                  child: const Text('Save Goal'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    targetController.dispose();
    currentController.dispose();
    if (result == null) return;

    await vm.saveSavingsGoal(
      id: existing?.id,
      title: result.title,
      targetAmount: result.target,
      currentAmount: result.current,
      deadline: result.deadline,
    );
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Savings goal "${result.title}" saved.')),
      );
  }

  Future<void> _openTopUpDialog(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: Text('Top Up "${goal.title}"'),
          content: SizedBox(
            width: 320,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Remaining: ${SpendWiseFormatters.formatMyr(goal.remaining)}',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Add Amount (RM)',
                      prefixText: 'RM ',
                    ),
                    validator: (raw) {
                      final val = double.tryParse((raw ?? '').trim());
                      if (val == null || val <= 0) {
                        return 'Enter a positive amount.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in const [20, 50, 100])
                        ActionChip(
                          label: Text('+RM $preset'),
                          onPressed: () {
                            final current =
                                double.tryParse(controller.text.trim()) ?? 0.0;
                            controller.text =
                                (current + preset).toStringAsFixed(0);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) return;
                Navigator.of(dialogContext)
                    .pop(double.parse(controller.text.trim()));
              },
              child: const Text('Add Savings'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    if (amount == null) return;

    await vm.topUpSavingsGoal(goal.id, amount);
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added ${SpendWiseFormatters.formatMyr(amount)} to ${goal.title}.',
          ),
        ),
      );
  }

  Future<void> _confirmDeleteGoal(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Delete savings goal?'),
          content: Text('Delete "${goal.title}" permanently from your goals?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await vm.deleteSavingsGoal(goal.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Deleted "${goal.title}".')));
  }
}

class _MonthSwitcherCard extends StatelessWidget {
  final String monthLabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const _MonthSwitcherCard({
    required this.monthLabel,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: SpendWiseTheme.elevatedCard(
        context,
        radius: SpendWiseTheme.controlRadius,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous month',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              monthLabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Next month',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _OverallBudgetCard extends StatelessWidget {
  final BudgetItem? budget;
  final double spent;
  final SpendWiseStatus status;
  final int percent;
  final VoidCallback onSetOrEdit;
  final VoidCallback? onDelete;

  const _OverallBudgetCard({
    required this.budget,
    required this.spent,
    required this.status,
    required this.percent,
    required this.onSetOrEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (budget == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: SpendWiseTheme.elevatedCard(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.shield_outlined,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Overall Monthly Budget',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Spent so far: ${SpendWiseFormatters.formatMyr(spent)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onSetOrEdit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Set Overall Monthly Budget'),
            ),
          ],
        ),
      );
    }

    final limit = budget!.limitAmount;
    final remaining = limit - spent;
    final statusColor = status.color(context);
    final progress = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Overall Monthly Budget',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromBudgetStatus(
                context,
                status,
                overrideLabel: '${status.label} ($percent%)',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            runSpacing: 6,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spent',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    SpendWiseFormatters.formatMyr(spent),
                    style: SpendWiseTheme.tabular(
                      theme.textTheme.headlineSmall!.copyWith(
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    remaining >= 0 ? 'Remaining' : 'Over by',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    SpendWiseFormatters.formatMyr(remaining.abs()),
                    style: SpendWiseTheme.tabular(
                      theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.14),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Limit: ${SpendWiseFormatters.formatMyr(limit)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit overall budget',
                onPressed: onSetOrEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete overall budget',
                  color: scheme.error,
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryBudgetCard extends StatelessWidget {
  final BudgetItem budget;
  final CategoryItem? category;
  final double spent;
  final double ratio;
  final int percent;
  final SpendWiseStatus status;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryBudgetCard({
    required this.budget,
    required this.category,
    required this.spent,
    required this.ratio,
    required this.percent,
    required this.status,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.name ?? 'Other';
    final statusColor = status.color(context);
    final remaining = budget.limitAmount - spent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(catIcon, color: catColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      catName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${SpendWiseFormatters.formatMyr(spent)} / '
                      '${SpendWiseFormatters.formatMyr(budget.limitAmount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SpendWiseTheme.tabular(
                        theme.textTheme.bodySmall!.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromBudgetStatus(
                context,
                status,
                overrideLabel: '${status.label} ($percent%)',
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.14),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining >= 0
                      ? '${SpendWiseFormatters.formatMyr(remaining)} left'
                      : 'Over by ${SpendWiseFormatters.formatMyr(remaining.abs())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpendWiseTheme.tabular(
                    theme.textTheme.labelMedium!.copyWith(
                      color: remaining >= 0
                          ? scheme.onSurfaceVariant
                          : statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit $catName budget',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Delete $catName budget',
                color: scheme.error,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProGoalsPromoCard extends StatelessWidget {
  final VoidCallback? onExplorePro;

  const _ProGoalsPromoCard({required this.onExplorePro});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.proBannerGradient,
        borderRadius: BorderRadius.circular(SpendWiseTheme.cardRadius),
        boxShadow: SpendWiseTheme.softCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: SpendWiseTheme.warmGold.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: Color(0xFFFCD34D),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Unlock Savings Goals',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Part of SpendWise Pro Pack (RM 5.90/mo)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: SpendWiseTheme.mintOnGradient,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Track semester fees, textbooks, or trip milestones alongside '
            'instant 80%/100% budget alerts and cloud backup.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: SpendWiseTheme.deepEmerald,
            ),
            onPressed: onExplorePro,
            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
            label: const Text('Explore SpendWise Pro'),
          ),
        ],
      ),
    );
  }
}

class _FallbackSavingsGoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final VoidCallback onTopUp;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _FallbackSavingsGoalCard({
    required this.goal,
    required this.onTopUp,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final pct = goal.isCompleted
        ? 'Reached'
        : '${(goal.progress * 100).round().clamp(0, 99)}%';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(
                  goal.isCompleted
                      ? Icons.emoji_events_rounded
                      : Icons.savings_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Due ${SpendWiseFormatters.formatShortDate(goal.deadline)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius:
                      BorderRadius.circular(SpendWiseTheme.pillRadius),
                ),
                child: Text(
                  pct,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: goal.progress,
            minHeight: 8,
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${SpendWiseFormatters.formatMyr(goal.currentAmount)} / '
                  '${SpendWiseFormatters.formatMyr(goal.targetAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpendWiseTheme.tabular(
                    theme.textTheme.bodySmall!.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onTopUp,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Top Up'),
              ),
              IconButton(
                tooltip: 'Edit goal',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Delete goal',
                color: scheme.error,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
