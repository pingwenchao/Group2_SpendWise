import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/savings_goal.dart';
import '../models/user_profile.dart';
import '../services/financial_health_service.dart';
import '../services/quota_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ios_components.dart';
import '../widgets/savings_goal_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import 'manage_categories_screen.dart';

/// Monthly Plan hub consolidating Financial Health Score & Forecast,
/// overall & per-category budgets, Savings Goals (Free: 1, Pro: 5, Ultra: ∞),
/// and Recurring Bills & Subscriptions.
class BudgetsGoalsScreen extends StatelessWidget {
  final PlanTier planTier;
  final VoidCallback? onOpenProUpgrade;
  final VoidCallback? onOpenRecurringBills;
  final VoidCallback? onOpenFinancialHealth;

  const BudgetsGoalsScreen({
    super.key,
    this.planTier = PlanTier.free,
    this.onOpenProUpgrade,
    this.onOpenRecurringBills,
    this.onOpenFinancialHealth,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final vm = context.watch<FinanceViewModel>();
    final overall = vm.overallBudget;
    final categoryBudgets = vm.categoryBudgets;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.budgetsTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: SpendWiseTheme.tonalFill(context),
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ManageCategoriesScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.category_rounded, size: 16),
              label: Text(l10n.budgetsCategoriesBtn),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SpendWiseTheme.pageHorizontalPadding,
            4,
            SpendWiseTheme.pageHorizontalPadding,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Compact Inline Month Pill
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      decoration: BoxDecoration(
                        color: SpendWiseTheme.mintSoft(context),
                        borderRadius: BorderRadius.circular(
                          SpendWiseTheme.pillRadius,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.commonPreviousMonth,
                            onPressed: vm.previousMonth,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 36,
                            ),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(34, 36),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              size: 19,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              SpendWiseFormatters.formatMonthLabel(
                                vm.selectedMonth,
                                localeCode: localeCode,
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.commonNextMonth,
                            onPressed: vm.nextMonth,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 36,
                            ),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(34, 36),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(
                              Icons.chevron_right_rounded,
                              size: 19,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 1.5 Financial Health Summary Card (consolidated into Plan tab)
                  if (onOpenFinancialHealth != null) ...[
                    _HealthSummaryCard(
                      vm: vm,
                      onTap: onOpenFinancialHealth!,
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 2. Overall Monthly Budget Card (Mint Aurora Remaining Focus)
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
                              l10n.budgetsOverallTitle,
                            )
                        : null,
                  ),
                  const SizedBox(height: 18),

                  // 3. Unified Grouped Category Budgets Card
                  SectionHeader(
                    title: l10n.budgetsCategorySection,
                    actionLabel: l10n.commonAddPlus,
                    onAction: () => _openBudgetDialog(context, vm),
                  ),
                  if (categoryBudgets.isEmpty)
                    EmptyStateCard(
                      icon: Icons.account_balance_wallet_outlined,
                      title: l10n.budgetsNoCatTitle,
                      subtitle: l10n.budgetsNoCatSubtitle,
                      actionLabel: l10n.budgetsAddCatBtn,
                      onAction: () => _openBudgetDialog(context, vm),
                    )
                  else
                    Container(
                      decoration: SpendWiseTheme.elevatedCard(context),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < categoryBudgets.length; i++) ...[
                            if (i > 0)
                              const Divider(indent: 62, endIndent: 16),
                            _CategoryBudgetCard(
                              grouped: true,
                              budget: categoryBudgets[i],
                              category: categoryBudgets[i].categoryId != null
                                  ? vm.categoryById[
                                      categoryBudgets[i].categoryId!]
                                  : null,
                              spent: vm.spentForBudget(categoryBudgets[i]),
                              ratio: vm.ratioForBudget(categoryBudgets[i]),
                              percent: vm.percentForBudget(categoryBudgets[i]),
                              status: vm.statusForBudget(categoryBudgets[i]),
                              onEdit: () => _openBudgetDialog(
                                context,
                                vm,
                                existing: categoryBudgets[i],
                              ),
                              onDelete: () => _confirmDeleteBudget(
                                context,
                                vm,
                                categoryBudgets[i],
                                vm.categoryById[categoryBudgets[i].categoryId]
                                        ?.localizedName(l10n) ??
                                    l10n.historyCategory,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),

                  // 4. Savings Goals Section (Free: 1, Pro: 5, Ultra: unlimited)
                  Builder(
                    builder: (context) {
                      final limits = QuotaService.limitsFor(planTier);
                      final maxGoals = limits.maxSavingsGoals;
                      final count = vm.savingsGoals.length;
                      final canAdd = limits.canCreateGoal(count);
                      final quotaSuffix = maxGoals == null
                          ? ' (${l10n.goalsCountTotal(count)})'
                          : ' (${l10n.goalsCountLimit(count, maxGoals)})';

                      void handleNewGoal() {
                        if (!canAdd) {
                          _showGoalLimitDialog(
                            context,
                            planTier: planTier,
                            maxGoals: maxGoals ?? 1,
                            onUpgrade: onOpenProUpgrade,
                          );
                          return;
                        }
                        _openGoalDialog(context, vm);
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(
                            title: '${l10n.goalsSectionTitle}$quotaSuffix',
                            actionLabel: l10n.goalsNewAction,
                            onAction: handleNewGoal,
                          ),
                          if (vm.savingsGoals.isEmpty)
                            EmptyStateCard(
                              icon: Icons.savings_rounded,
                              title: l10n.goalsNoGoalsTitle,
                              subtitle: l10n.goalsNoGoalsSubtitle,
                              actionLabel: l10n.goalsCreateBtn,
                              onAction: handleNewGoal,
                            )
                          else
                            Column(
                              children: [
                                for (final goal in vm.savingsGoals) ...[
                                  SavingsGoalCard(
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
                      );
                    },
                  ),
                  if (onOpenRecurringBills != null) ...[
                    const SizedBox(height: 18),
                    _RecurringSummaryCard(
                      activeCount:
                          vm.recurringRules.where((r) => r.isActive).length,
                      dueCount: vm.upcomingDueRules.length,
                      onTap: onOpenRecurringBills!,
                    ),
                  ],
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
    final decimals =
        CurrencyCatalog.byCode(SpendWiseFormatters.activeCurrencyCode).decimals;
    final amountController = TextEditingController(
      text: existing != null ? existing.limitAmount.toStringAsFixed(decimals) : '',
    );

    String? selectedCategoryId = forceOverall
        ? null
        : existing != null
            ? (existing.isOverall ? null : existing.categoryId)
            : (vm.categories.isNotEmpty ? vm.categories.first.id : null);

    final result = await showDialog<({String? categoryId, double limit})>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final localeCode = Localizations.localeOf(dialogContext).languageCode;
        final currencyCode = SpendWiseFormatters.activeCurrencyCode;
        final currencyPrefix = SpendWiseFormatters.currencyPrefix();
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              scrollable: true,
              title: Text(
                existing == null
                    ? l10n.budgetsSetDialogTitle
                    : l10n.budgetsEditDialogTitle,
              ),
              content: SizedBox(
                width: 340,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.budgetsMonthPrefix(
                          SpendWiseFormatters.formatMonthLabel(
                            vm.selectedMonth,
                            localeCode: localeCode,
                          ),
                        ),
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
                        decoration: InputDecoration(
                          labelText: l10n.budgetsScopeLabel,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              l10n.budgetsOverallTitle,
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
                                      cat.localizedName(l10n),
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
                                      l10n.budgetsExistingLimit(
                                        SpendWiseFormatters.formatMyr(
                                          dup.limitAmount,
                                        ),
                                      ),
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
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: decimals > 0,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            decimals == 0
                                ? RegExp(r'^\d*')
                                : RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.budgetsMonthlyLimitLabel(currencyCode),
                          prefixText: currencyPrefix,
                          hintText: decimals == 0 ? '50000' : '500.00',
                        ),
                        validator: (raw) {
                          final val = double.tryParse((raw ?? '').trim());
                          if (val == null || val <= 0) {
                            return l10n.addAmountHintPositive;
                          }
                          if (val > FinanceViewModel.maxBudgetAmount) {
                            return l10n.addAmountHintMax;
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
                  child: Text(l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() != true) return;
                    Navigator.of(dialogContext).pop((
                      categoryId: selectedCategoryId,
                      limit: double.parse(amountController.text.trim()),
                    ));
                  },
                  child: Text(l10n.budgetsSaveBtn),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();
    if (result == null) return;

    try {
      await vm.saveBudget(
        id: existing?.id,
        categoryId: result.categoryId,
        limitAmount: result.limit,
      );
      HapticFeedback.lightImpact();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.budgetsSavedMsg)));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.commonGenericError)));
    }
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
        final l10n = dialogContext.l10n;
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(l10n.budgetsRemoveTitle),
          content: Text(l10n.budgetsRemoveBody(label)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonRemove),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await vm.deleteBudget(budget.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.budgetsRemovedMsg(label))),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.commonGenericError)));
    }
  }

  Future<void> _openGoalDialog(
    BuildContext context,
    FinanceViewModel vm, {
    SavingsGoal? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final decimals =
        CurrencyCatalog.byCode(SpendWiseFormatters.activeCurrencyCode).decimals;
    final titleController = TextEditingController(text: existing?.title ?? '');
    final targetController = TextEditingController(
      text: existing != null
          ? existing.targetAmount.toStringAsFixed(decimals)
          : '',
    );
    final currentController = TextEditingController(
      text: existing != null
          ? existing.currentAmount.toStringAsFixed(decimals)
          : (decimals == 0 ? '0' : '0.00'),
    );
    DateTime deadline =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 90));

    final result = await showDialog<
        ({String title, double target, double? current, DateTime deadline})>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final localeCode = Localizations.localeOf(dialogContext).languageCode;
        final currencyCode = SpendWiseFormatters.activeCurrencyCode;
        final currencyPrefix = SpendWiseFormatters.currencyPrefix();
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              scrollable: true,
              title: Text(
                existing == null ? l10n.goalsNewTitle : l10n.goalsEditTitle,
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
                        decoration: InputDecoration(
                          labelText: l10n.goalsTitleLabel,
                          hintText: l10n.goalsTitleHint,
                          counterText: '',
                        ),
                        validator: (raw) {
                          if ((raw ?? '').trim().isEmpty) {
                            return l10n.goalsTitleEmpty;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: targetController,
                        keyboardType: TextInputType.numberWithOptions(
                          decimal: decimals > 0,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            decimals == 0
                                ? RegExp(r'^\d*')
                                : RegExp(r'^\d*\.?\d{0,2}'),
                          ),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.goalsTargetLabel(currencyCode),
                          prefixText: currencyPrefix,
                        ),
                        validator: (raw) {
                          final val = double.tryParse((raw ?? '').trim());
                          if (val == null || val <= 0) {
                            return l10n.addAmountHintPositive;
                          }
                          if (val > FinanceViewModel.maxSavingsGoalAmount) {
                            return l10n.addAmountHintMax;
                          }
                          return null;
                        },
                      ),
                      if (existing != null) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: currentController,
                          keyboardType: TextInputType.numberWithOptions(
                            decimal: decimals > 0,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              decimals == 0
                                  ? RegExp(r'^\d*')
                                  : RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: InputDecoration(
                            labelText:
                                l10n.goalsCurrentSavedLabel(currencyCode),
                            prefixText: currencyPrefix,
                          ),
                          validator: (raw) {
                            final val = double.tryParse((raw ?? '').trim());
                            if (val == null || val < 0) {
                              return l10n.addAmountHintEmpty;
                            }
                            if (val > FinanceViewModel.maxSavingsGoalAmount) {
                              return l10n.addAmountHintMax;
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
                          l10n.goalsDeadlineLabel(
                            SpendWiseFormatters.formatShortDate(
                              deadline,
                              localeCode: localeCode,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.commonCancel),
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
                  child: Text(l10n.goalsSaveBtn),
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

    try {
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
          SnackBar(content: Text(context.l10n.goalsSavedMsg(result.title))),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.commonGenericError)));
    }
  }

  Future<void> _openTopUpDialog(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final formKey = GlobalKey<FormState>();
    final decimals =
        CurrencyCatalog.byCode(SpendWiseFormatters.activeCurrencyCode).decimals;
    final controller = TextEditingController();

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final currencyCode = SpendWiseFormatters.activeCurrencyCode;
        final currencyPrefix = SpendWiseFormatters.currencyPrefix();
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.goalsTopUpTitle(goal.title)),
          content: SizedBox(
            width: 320,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${l10n.goalsRemainingField}: ${SpendWiseFormatters.formatMyr(goal.remaining)}',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: controller,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: decimals > 0,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        decimals == 0
                            ? RegExp(r'^\d*')
                            : RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.goalsAddAmountLabel(currencyCode),
                      prefixText: currencyPrefix,
                    ),
                    validator: (raw) {
                      final val = double.tryParse((raw ?? '').trim());
                      if (val == null || val <= 0) {
                        return l10n.addAmountHintPositive;
                      }
                      if (goal.currentAmount + val >
                          FinanceViewModel.maxSavingsGoalAmount) {
                        return l10n.addAmountHintMax;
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
                          label: Text('+$currencyPrefix$preset'),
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
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) return;
                Navigator.of(dialogContext)
                    .pop(double.parse(controller.text.trim()));
              },
              child: Text(l10n.goalsAddSavingsBtn),
            ),
          ],
        );
      },
    );

    controller.dispose();
    if (amount == null) return;

    try {
      await vm.topUpSavingsGoal(goal.id, amount);
      HapticFeedback.mediumImpact();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.goalsToppedUpMsg(
                SpendWiseFormatters.formatMyr(amount),
                goal.title,
              ),
            ),
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.commonGenericError)));
    }
  }

  Future<void> _confirmDeleteGoal(
    BuildContext context,
    FinanceViewModel vm,
    SavingsGoal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(l10n.goalsDeleteTitle),
          content: Text(l10n.goalsDeleteBody(goal.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.commonDelete),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    try {
      await vm.deleteSavingsGoal(goal.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.goalsDeletedMsg(goal.title))),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.commonGenericError)));
    }
  }
}

class _HealthSummaryCard extends StatelessWidget {
  final FinanceViewModel vm;
  final VoidCallback onTap;

  const _HealthSummaryCard({
    required this.vm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final report = FinancialHealthService.evaluateFromViewModel(
      vm,
      currencyCode: SpendWiseFormatters.activeCurrencyCode,
    );
    final scoreColor = report.totalScore >= 75
        ? SpendWiseStatus.onTrack.color(context)
        : (report.totalScore >= 50
            ? SpendWiseStatus.nearLimit.color(context)
            : SpendWiseStatus.overBudget.color(context));
    final forecastText = SpendWiseFormatters.formatMyr(
      report.forecast.projectedMonthEndExpense,
    );

    return Container(
      decoration: SpendWiseTheme.aiStageCardDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scoreColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: scoreColor.withValues(alpha: 0.38),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${report.totalScore}',
                      style: SpendWiseTheme.tabular(
                        TextStyle(
                          color: scoreColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              l10n.healthTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: scoreColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              report.grade,
                              style: TextStyle(
                                color: scoreColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.planHealthForecast(forecastText),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecurringSummaryCard extends StatelessWidget {
  final int activeCount;
  final int dueCount;
  final VoidCallback onTap;

  const _RecurringSummaryCard({
    required this.activeCount,
    required this.dueCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final nearColor = SpendWiseStatus.nearLimit.color(context);

    return Container(
      decoration: SpendWiseTheme.elevatedCard(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: const AppleSettingsIconBadge(
            icon: Icons.event_repeat_rounded,
            color: SpendWiseTheme.brandTeal,
          ),
          title: Text(
            l10n.recurringTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            dueCount > 0
                ? l10n.planRecurringDueSub(activeCount, dueCount)
                : l10n.planRecurringActiveSub(activeCount),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: dueCount > 0 ? nearColor : scheme.onSurfaceVariant,
              fontWeight: dueCount > 0 ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
        ),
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
    final l10n = context.l10n;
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
                        l10n.budgetsOverallTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l10n.budgetsSpentSoFar(
                          SpendWiseFormatters.formatMyr(spent),
                        ),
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
              label: Text(l10n.budgetsSetOverallBtn),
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
      decoration: SpendWiseTheme.heroAuroraDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining >= 0
                      ? l10n.budgetsRemainingAvail
                      : l10n.budgetsOverBy,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromBudgetStatus(
                context,
                status,
                overrideLabel: '${status.localizedLabel(l10n)} ($percent%)',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            SpendWiseFormatters.formatMyr(remaining.abs()),
            style: SpendWiseTheme.tabular(
              theme.textTheme.headlineLarge!.copyWith(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.2,
                color: remaining >= 0 ? scheme.onSurface : statusColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            child: Container(
              height: 8,
              color: SpendWiseTheme.tonalFill(context),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: status == SpendWiseStatus.onTrack
                        ? SpendWiseTheme.primaryGradient
                        : null,
                    color: status == SpendWiseStatus.onTrack ? null : statusColor,
                    borderRadius: BorderRadius.circular(
                      SpendWiseTheme.pillRadius,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.budgetsSpent}: ${SpendWiseFormatters.formatMyr(spent)} · '
                  '${l10n.budgetsLimitLabel(SpendWiseFormatters.formatMyr(limit))}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpendWiseTheme.tabular(
                    theme.textTheme.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit overall budget',
                onPressed: onSetOrEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete overall budget',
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

class _CategoryBudgetCard extends StatelessWidget {
  final BudgetItem budget;
  final CategoryItem? category;
  final double spent;
  final double ratio;
  final int percent;
  final SpendWiseStatus status;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool grouped;

  const _CategoryBudgetCard({
    required this.budget,
    required this.category,
    required this.spent,
    required this.ratio,
    required this.percent,
    required this.status,
    required this.onEdit,
    required this.onDelete,
    this.grouped = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.localizedName(l10n) ?? l10n.commonOther;
    final statusColor = status.color(context);
    final remaining = budget.limitAmount - spent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: grouped ? null : SpendWiseTheme.elevatedCard(context),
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
                overrideLabel: '${status.localizedLabel(l10n)} ($percent%)',
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: ratio.clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            color: statusColor,
            backgroundColor: SpendWiseTheme.tonalFill(context),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining >= 0
                      ? l10n.budgetsLeft(
                          SpendWiseFormatters.formatMyr(remaining),
                        )
                      : l10n.budgetsOverByValue(
                          SpendWiseFormatters.formatMyr(remaining.abs()),
                        ),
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

Future<void> _showGoalLimitDialog(
  BuildContext context, {
  required PlanTier planTier,
  required int maxGoals,
  VoidCallback? onUpgrade,
}) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final l10n = dialogContext.l10n;
      return AlertDialog(
        scrollable: true,
        title: Text(l10n.goalsLimitReachedTitle),
        content: Text(
          l10n.goalsLimitReachedBody(planTier.localizedName(l10n), maxGoals),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonClose),
          ),
          if (onUpgrade != null)
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onUpgrade();
              },
              child: Text(l10n.goalsUpgradeBtn),
            ),
        ],
      );
    },
  );
}
