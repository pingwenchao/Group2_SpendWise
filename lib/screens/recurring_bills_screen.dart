import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/currency_config.dart';
import '../models/recurring_rule.dart';
import '../models/transaction_item.dart';
import '../models/user_profile.dart';
import '../services/quota_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ios_components.dart';
import '../widgets/status_badge.dart';

/// Recurring Bills & Subscriptions management screen synced via SQLite v4 and
/// Firestore (`Free`: 2 rules max, `Pro` & `Ultra`: unlimited).
class RecurringBillsScreen extends StatelessWidget {
  final PlanTier planTier;
  final VoidCallback? onOpenPlans;
  final Future<void> Function(TransactionItem saved)? onAfterRulePaid;

  const RecurringBillsScreen({
    super.key,
    required this.planTier,
    this.onOpenPlans,
    this.onAfterRulePaid,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final vm = context.watch<FinanceViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final limits = QuotaService.limitsFor(planTier);
    final rules = vm.recurringRules;
    final quotaText = limits.maxRecurringRules == null
        ? l10n.recurringCountTotal(rules.length)
        : l10n.recurringCountLimit(rules.length, limits.maxRecurringRules!);
    final now = DateTime.now();

    void handleAdd() {
      if (!limits.canCreateRecurringRule(rules.length)) {
        _showLimitDialog(context, limits.maxRecurringRules ?? 2);
        return;
      }
      _openRuleDialog(context, vm);
    }

    return Scaffold(
      appBar: AppBar(
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.recurringTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SpendWiseTheme.mintSoft(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  quotaText,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          AppleHeaderIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.recurringNewBtn,
            onPressed: handleAdd,
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SpendWiseTheme.pageHorizontalPadding,
            8,
            SpendWiseTheme.pageHorizontalPadding,
            32,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: rules.isEmpty
                  ? EmptyStateCard(
                      icon: Icons.event_repeat_rounded,
                      title: l10n.recurringEmptyTitle,
                      subtitle: l10n.recurringEmptySubtitle,
                      actionLabel: l10n.recurringNewBtn,
                      onAction: handleAdd,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final rule in rules) ...[
                          _RecurringRuleCard(
                            rule: rule,
                            category: vm.categoryById[rule.categoryId],
                            daysUntilDue: rule.daysUntilDue(now),
                            localeCode: localeCode,
                            onToggleActive: (active) async {
                              try {
                                await vm.toggleRecurringRuleActive(
                                  rule.id,
                                  active,
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.commonGenericError),
                                    ),
                                  );
                              }
                            },
                            onMarkPaid: () async {
                              try {
                                final saved =
                                    await vm.markRecurringRulePaid(rule.id);
                                if (!context.mounted) return;
                                HapticFeedback.mediumImpact();
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.recurringPaidMsg(
                                          rule.title,
                                          SpendWiseFormatters.formatMyr(
                                            saved.amount,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                if (onAfterRulePaid != null) {
                                  await onAfterRulePaid!(saved);
                                }
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.commonGenericError),
                                    ),
                                  );
                              }
                            },
                            onEdit: () =>
                                _openRuleDialog(context, vm, existing: rule),
                            onDelete: () =>
                                _confirmDelete(context, vm, rule),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showLimitDialog(BuildContext context, int maxRules) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.recurringLimitTitle),
          content: Text(l10n.recurringLimitBody(maxRules)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonClose),
            ),
            if (onOpenPlans != null)
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onOpenPlans!();
                },
                child: Text(l10n.goalsUpgradeBtn),
              ),
          ],
        );
      },
    );
  }

  Future<void> _openRuleDialog(
    BuildContext context,
    FinanceViewModel vm, {
    RecurringRule? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final decimals =
        CurrencyCatalog.byCode(SpendWiseFormatters.activeCurrencyCode).decimals;
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(decimals) : '',
    );
    TransactionType type = existing?.type ?? TransactionType.expense;
    RecurringFrequency frequency =
        existing?.frequency ?? RecurringFrequency.monthly;
    String? categoryId = existing?.categoryId ??
        (vm.categories.isNotEmpty ? vm.categories.first.id : null);
    DateTime nextDue = existing?.nextDueDate ?? DateTime.now();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dL10n = dialogContext.l10n;
        final localeCode = Localizations.localeOf(dialogContext).languageCode;
        final prefix = SpendWiseFormatters.currencyPrefix();
        return StatefulBuilder(
          builder: (context, setModalState) => AlertDialog(
            scrollable: true,
            title: Text(
              existing == null
                  ? dL10n.recurringNewTitle
                  : dL10n.recurringEditTitle,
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
                        labelText: dL10n.recurringTitleLabel,
                        hintText: dL10n.recurringTitleHint,
                        counterText: '',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? dL10n.recurringTitleEmpty : null,
                    ),
                    const SizedBox(height: 10),
                    AppleSegmentedControl<TransactionType>(
                      value: type,
                      segments: [
                        (
                          value: TransactionType.expense,
                          label: dL10n.commonExpense,
                        ),
                        (
                          value: TransactionType.income,
                          label: dL10n.commonIncome,
                        ),
                      ],
                      onChanged: (next) => setModalState(() => type = next),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          TextInputType.numberWithOptions(decimal: decimals > 0),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          decimals == 0
                              ? RegExp(r'^\d*')
                              : RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: InputDecoration(
                        labelText: type == TransactionType.income
                            ? dL10n.addIncomeAmount
                            : dL10n.addExpenseAmount,
                        prefixText: prefix,
                      ),
                      validator: (raw) {
                        final val = double.tryParse((raw ?? '').trim());
                        if (val == null || val <= 0) {
                          return dL10n.addAmountHintPositive;
                        }
                        if (val > FinanceViewModel.maxTransactionAmount) {
                          return dL10n.addAmountHintMax;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    if (vm.categories.isNotEmpty)
                      DropdownButtonFormField<String>(
                        initialValue: vm.categories.any((c) => c.id == categoryId)
                            ? categoryId
                            : vm.categories.first.id,
                        isExpanded: true,
                        decoration:
                            InputDecoration(labelText: dL10n.addCategoryLabel),
                        items: [
                          for (final c in vm.categories)
                            DropdownMenuItem(
                              value: c.id,
                              child: Text(
                                c.localizedName(dL10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setModalState(() => categoryId = v),
                      ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<RecurringFrequency>(
                      initialValue: frequency,
                      isExpanded: true,
                      decoration:
                          InputDecoration(labelText: dL10n.recurringFreqLabel),
                      items: [
                        DropdownMenuItem(
                          value: RecurringFrequency.monthly,
                          child: Text(dL10n.recurringMonthly),
                        ),
                        DropdownMenuItem(
                          value: RecurringFrequency.weekly,
                          child: Text(dL10n.recurringWeekly),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => frequency = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: nextDue,
                          firstDate: DateTime(now.year - 1),
                          lastDate: DateTime(now.year + 5),
                        );
                        if (picked != null) {
                          setModalState(() => nextDue = picked);
                        }
                      },
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        dL10n.recurringDueDateLabel(
                          SpendWiseFormatters.formatShortDate(
                            nextDue,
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
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(dL10n.commonCancel),
              ),
              FilledButton(
                onPressed: () {
                  if (formKey.currentState?.validate() != true) return;
                  Navigator.of(dialogContext).pop(true);
                },
                child: Text(dL10n.commonSave),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true && categoryId != null) {
      try {
        await vm.saveRecurringRule(
          id: existing?.id,
          title: titleController.text.trim(),
          amount: double.parse(amountController.text.trim()),
          categoryId: categoryId!,
          type: type,
          frequency: frequency,
          nextDueDate: nextDue,
          isActive: existing?.isActive ?? true,
        );
        HapticFeedback.lightImpact();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(context.l10n.commonGenericError)),
            );
        }
      }
    }
    titleController.dispose();
    amountController.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FinanceViewModel vm,
    RecurringRule rule,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dL10n = dialogContext.l10n;
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(dL10n.recurringDeleteTitle),
          content: Text(dL10n.recurringDeleteBody(rule.title)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dL10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dL10n.commonDelete),
            ),
          ],
        );
      },
    );
    if (ok == true) {
      try {
        await vm.deleteRecurringRule(rule.id);
        HapticFeedback.lightImpact();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(context.l10n.commonGenericError)),
            );
        }
      }
    }
  }
}

class _RecurringRuleCard extends StatelessWidget {
  final RecurringRule rule;
  final dynamic category;
  final int daysUntilDue;
  final String localeCode;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onMarkPaid;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringRuleCard({
    required this.rule,
    required this.category,
    required this.daysUntilDue,
    required this.localeCode,
    required this.onToggleActive,
    required this.onMarkPaid,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final freqLabel = rule.frequency == RecurringFrequency.weekly
        ? l10n.recurringWeekly
        : l10n.recurringMonthly;

    final String dueLabel;
    final Color dueColor;
    if (!rule.isActive) {
      dueLabel = l10n.recurringPaused;
      dueColor = scheme.onSurfaceVariant;
    } else if (daysUntilDue < 0) {
      dueLabel = l10n.recurringOverdue(-daysUntilDue);
      dueColor = SpendWiseStatus.overBudget.color(context);
    } else if (daysUntilDue == 0) {
      dueLabel = l10n.recurringDueToday;
      dueColor = SpendWiseStatus.nearLimit.color(context);
    } else {
      dueLabel = l10n.recurringDueIn(daysUntilDue);
      dueColor = daysUntilDue <= 7
          ? SpendWiseStatus.nearLimit.color(context)
          : SpendWiseStatus.onTrack.color(context);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    (category?.color as Color? ?? scheme.primary)
                        .withValues(alpha: 0.14),
                child: Icon(
                  category?.icon as IconData? ?? Icons.event_repeat_rounded,
                  color: category?.color as Color? ?? scheme.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$freqLabel · ${SpendWiseFormatters.formatShortDate(rule.nextDueDate, localeCode: localeCode)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                SpendWiseFormatters.formatSignedMyr(rule.amount, rule.type),
                style: SpendWiseTheme.tabular(
                  theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: dueLabel,
                icon: Icons.schedule_rounded,
                color: dueColor,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  Switch(
                    value: rule.isActive,
                    onChanged: onToggleActive,
                  ),
                  FilledButton.tonal(
                    onPressed: rule.isActive ? onMarkPaid : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: Text(
                      l10n.recurringMarkPaid,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                  ),
                  IconButton(
                    color: scheme.error,
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
