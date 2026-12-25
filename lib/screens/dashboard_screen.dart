import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/budget_item.dart';
import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/recurring_rule.dart';
import '../models/transaction_item.dart';
import '../models/user_profile.dart';
import '../services/financial_health_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/hero_balance_card.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import '../widgets/transaction_detail_sheet.dart';
import 'add_transaction_screen.dart';

/// Emerald Fintech Home Dashboard displaying:
/// 1. Emerald gradient Hero wallet card with month switcher & optional TTS button
/// 2. 4 circular quick action shortcuts (Expense, Receipt, Budget, Export)
/// 3. Pro 80%/100% budget alert banner (or soft Pro guidance for Free tier)
/// 4. 3-tile monthly insights (Daily Avg, Savings Rate, Top Category)
/// 5. Interactive `fl_chart` Analytics card (Donut Categories w/ Expense/Income
///    toggle & tap highlight, plus 6-Month grouped BarChart w/ touch tooltips)
/// 6. Recent Transactions list (up to 6 entries) with detail bottom sheet
class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenAdd;
  final VoidCallback? onOpenAddWithReceipt;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenExport;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenProUpgrade;
  final VoidCallback? onOpenAiAssistant;
  final VoidCallback? onOpenBillSplitter;
  final VoidCallback? onOpenRecurringBills;
  final VoidCallback? onOpenFinancialHealth;
  final Future<void> Function(RecurringRule rule)? onQuickPayRecurring;
  final VoidCallback? onToggleTheme;
  final VoidCallback? onLoadSampleData;
  final bool isDarkMode;
  final bool isPro;
  final PlanTier planTier;
  final VoidCallback? onSpeakSummary;
  final bool isSpeaking;
  final void Function(TransactionItem tx)? onEditTransaction;
  final void Function(TransactionItem tx)? onPreviewReceipt;

  const DashboardScreen({
    super.key,
    this.onOpenAdd,
    this.onOpenAddWithReceipt,
    this.onOpenBudgets,
    this.onOpenExport,
    this.onOpenHistory,
    this.onOpenProUpgrade,
    this.onOpenAiAssistant,
    this.onOpenBillSplitter,
    this.onOpenRecurringBills,
    this.onOpenFinancialHealth,
    this.onQuickPayRecurring,
    this.onToggleTheme,
    this.onLoadSampleData,
    this.isDarkMode = false,
    this.isPro = false,
    this.planTier = PlanTier.free,
    this.onSpeakSummary,
    this.isSpeaking = false,
    this.onEditTransaction,
    this.onPreviewReceipt,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

enum _AnalyticsTab { categories, sixMonth }

class _DashboardScreenState extends State<DashboardScreen> {
  _AnalyticsTab _analyticsTab = _AnalyticsTab.categories;
  TransactionType _pieType = TransactionType.expense;
  int _touchedPieIndex = -1;

  void _openEdit(BuildContext context, TransactionItem tx) {
    if (widget.onEditTransaction != null) {
      widget.onEditTransaction!(tx);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddTransactionScreen(initialTransaction: tx),
      ),
    );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    FinanceViewModel vm,
    TransactionItem tx,
  ) async {
    final l10n = context.l10n;
    try {
      await vm.deleteTransaction(tx.id);
      HapticFeedback.lightImpact();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.dashDeletedTx(
                SpendWiseFormatters.formatSignedMyr(tx.amount, tx.type),
              ),
            ),
            action: SnackBarAction(
              label: l10n.commonUndo,
              onPressed: () {
                vm.restoreTransaction(tx).catchError((Object e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text(l10n.dashUndoFailed('$e'))),
                    );
                });
              },
            ),
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.dashDeleteFailed('$e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final vm = context.watch<FinanceViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final monthLabel = SpendWiseFormatters.formatMonthLabel(
      vm.selectedMonth,
      localeCode: localeCode,
    );
    final alerts = vm.alertedBudgets;
    final recent = vm.recentMonthTransactions;

    final overallBudget = vm.overallBudget;
    final statusLabel = overallBudget != null
        ? '${vm.statusForBudget(overallBudget).localizedLabel(l10n)} (${vm.percentForBudget(overallBudget)}%)'
        : (vm.totalIncome > 0 && vm.totalExpense > vm.totalIncome
            ? l10n.heroExceedsIncome
            : l10n.statusOnTrack);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: SpendWiseTheme.heroGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'SpendWise',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.isPro || widget.planTier != PlanTier.free) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: SpendWiseTheme.proBannerGradient,
                  borderRadius:
                      BorderRadius.circular(SpendWiseTheme.pillRadius),
                ),
                child: Text(
                  (widget.planTier == PlanTier.ultra
                          ? PlanTier.ultra
                          : PlanTier.pro)
                      .localizedBadge(l10n),
                  style: const TextStyle(
                    color: Color(0xFFFCD34D),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (widget.onOpenAiAssistant != null)
            IconButton(
              tooltip: l10n.aiTitle,
              onPressed: widget.onOpenAiAssistant,
              icon: const Icon(Icons.auto_awesome_rounded),
            ),
          if (widget.onToggleTheme != null)
            IconButton(
              tooltip: widget.isDarkMode
                  ? l10n.commonLightMode
                  : l10n.commonDarkMode,
              onPressed: widget.onToggleTheme,
              icon: Icon(
                widget.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: vm.refreshAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (vm.isLoading && vm.transactions.isEmpty) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: 12),
                    ],
                    if (vm.errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(
                            SpendWiseTheme.controlRadius,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: scheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                vm.errorMessage!,
                                style: TextStyle(
                                  color: scheme.onErrorContainer,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: vm.refreshAll,
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // 1. Emerald Gradient Hero Wallet Card
                    HeroBalanceCard(
                      monthLabel: monthLabel,
                      netBalanceText:
                          SpendWiseFormatters.formatMyr(vm.netBalance),
                      incomeText:
                          SpendWiseFormatters.formatMyr(vm.totalIncome),
                      expenseText:
                          SpendWiseFormatters.formatMyr(vm.totalExpense),
                      budgetProgress: vm.overallBudgetProgress,
                      status: vm.overallBudgetStatus,
                      statusLabel: statusLabel,
                      onPreviousMonth: () {
                        setState(() => _touchedPieIndex = -1);
                        vm.previousMonth();
                      },
                      onNextMonth: () {
                        setState(() => _touchedPieIndex = -1);
                        vm.nextMonth();
                      },
                      onSpeakSummary: widget.onSpeakSummary,
                      isSpeaking: widget.isSpeaking,
                    ),
                    const SizedBox(height: 16),

                    // 2. 4 Circular Quick Action Buttons
                    _QuickActionsRow(
                      onExpense: widget.onOpenAdd,
                      onReceipt:
                          widget.onOpenAddWithReceipt ?? widget.onOpenAdd,
                      onBudget: widget.onOpenBudgets,
                      onExport: widget.onOpenExport,
                    ),
                    const SizedBox(height: 14),

                    if (widget.onOpenAiAssistant != null) ...[
                      InkWell(
                        borderRadius:
                            BorderRadius.circular(SpendWiseTheme.cardRadius),
                        onTap: widget.onOpenAiAssistant,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: SpendWiseTheme.elevatedCard(context),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  gradient: SpendWiseTheme.heroGradient,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFFFFD572),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.aiHomeCardTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      l10n.aiHomeCardSubtitle,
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
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    if (widget.onOpenBillSplitter != null ||
                        widget.onOpenRecurringBills != null) ...[
                      Row(
                        children: [
                          if (widget.onOpenBillSplitter != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: widget.onOpenBillSplitter,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  l10n.splitterTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          if (widget.onOpenBillSplitter != null &&
                              widget.onOpenRecurringBills != null)
                            const SizedBox(width: 8),
                          if (widget.onOpenRecurringBills != null)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: widget.onOpenRecurringBills,
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.event_repeat_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  l10n.recurringShortTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (vm.upcomingDueRules.isNotEmpty) ...[
                      InkWell(
                        borderRadius:
                            BorderRadius.circular(SpendWiseTheme.cardRadius),
                        onTap: widget.onOpenRecurringBills,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: SpendWiseStatus.nearLimit
                                .color(context)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(
                              SpendWiseTheme.cardRadius,
                            ),
                            border: Border.all(
                              color: SpendWiseStatus.nearLimit
                                  .color(context)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.event_repeat_rounded,
                                color: SpendWiseStatus.nearLimit.color(context),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.recurringBannerTitle(
                                        vm.upcomingDueRules.length,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${vm.upcomingDueRules.first.title} · ${SpendWiseFormatters.formatMyr(vm.upcomingDueRules.first.amount)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.onQuickPayRecurring != null)
                                FilledButton.tonal(
                                  onPressed: () => widget.onQuickPayRecurring!(
                                    vm.upcomingDueRules.first,
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: Text(l10n.recurringQuickPay),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    if (widget.onOpenFinancialHealth != null) ...[
                      Builder(
                        builder: (context) {
                          final report =
                              FinancialHealthService.evaluateFromViewModel(
                            vm,
                            currencyCode: SpendWiseFormatters.activeCurrencyCode,
                          );
                          final scoreColor = report.totalScore >= 70
                              ? SpendWiseStatus.onTrack.color(context)
                              : (report.totalScore >= 50
                                  ? SpendWiseStatus.nearLimit.color(context)
                                  : SpendWiseStatus.overBudget.color(context));
                          return InkWell(
                            borderRadius: BorderRadius.circular(
                              SpendWiseTheme.cardRadius,
                            ),
                            onTap: widget.onOpenFinancialHealth,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: SpendWiseTheme.elevatedCard(context),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor:
                                        scoreColor.withValues(alpha: 0.14),
                                    child: Text(
                                      '${report.totalScore}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: scoreColor,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${l10n.healthCardTitle} · ${report.grade}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${l10n.healthProjectedEnd}: ${SpendWiseFormatters.formatMyr(report.forecast.projectedMonthEndExpense)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 3. Pro Budget Alert Banner (80%/100%)
                    if (widget.isPro && alerts.isNotEmpty) ...[
                      _BudgetAlertBanner(
                        alerts: alerts,
                        vm: vm,
                        onTap: widget.onOpenBudgets,
                      ),
                      const SizedBox(height: 16),
                    ] else if (!widget.isPro &&
                        (alerts.isNotEmpty || vm.budgets.isNotEmpty)) ...[
                      _FreeAlertHintCard(
                        alertCount: alerts.length,
                        onUpgrade: widget.onOpenProUpgrade,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 4. 3-Column Monthly Insights
                    _MonthlyInsightsRow(
                      dailyAvg:
                          SpendWiseFormatters.formatMyr(vm.dailyAverageExpense),
                      savingsRate: '${vm.savingsRatePercent}%',
                      savingsRatePositive: vm.savingsRatePercent >= 0,
                      topCategoryName:
                          vm.topExpenseCategory?.category.localizedName(l10n) ??
                              l10n.commonNone,
                      topCategoryColor:
                          vm.topExpenseCategory?.category.color ??
                              scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 18),

                    // 5. Interactive fl_chart Analytics Card
                    _buildAnalyticsCard(context, vm, monthLabel),
                    const SizedBox(height: 18),

                    // 6. Recent Transactions (max 6)
                    SectionHeader(
                      title: l10n.dashRecentTransactions,
                      actionLabel:
                          widget.onOpenHistory != null ? l10n.commonSeeAll : null,
                      onAction: widget.onOpenHistory,
                    ),
                    if (recent.isEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          EmptyStateCard(
                            icon: Icons.receipt_long_rounded,
                            title: l10n.dashNoRecordsInMonth(monthLabel),
                            subtitle: l10n.dashNoRecordsSubtitle,
                            actionLabel: widget.onOpenAdd != null
                                ? l10n.dashAddFirstTx
                                : null,
                            onAction: widget.onOpenAdd,
                          ),
                          if (vm.transactions.isEmpty &&
                              widget.onLoadSampleData != null) ...[
                            const SizedBox(height: 8),
                            Center(
                              child: TextButton.icon(
                                onPressed: widget.onLoadSampleData,
                                icon: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 18,
                                ),
                                label: Text(l10n.dashTrySampleData),
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      Container(
                        decoration: SpendWiseTheme.elevatedCard(context),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (int i = 0; i < recent.length; i++) ...[
                              _RecentTransactionRow(
                                tx: recent[i],
                                category:
                                    vm.categoryById[recent[i].categoryId],
                                onTap: () {
                                  final tx = recent[i];
                                  TransactionDetailSheet.show(
                                    context,
                                    transaction: tx,
                                    category: vm.categoryById[tx.categoryId],
                                    onEdit: () => _openEdit(context, tx),
                                    onDelete: () =>
                                        _deleteWithUndo(context, vm, tx),
                                    onPreviewReceipt:
                                        widget.onPreviewReceipt != null
                                            ? () =>
                                                widget.onPreviewReceipt!(tx)
                                            : null,
                                  );
                                },
                              ),
                              if (i < recent.length - 1)
                                const Divider(indent: 68, endIndent: 16),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsCard(
    BuildContext context,
    FinanceViewModel vm,
    String monthLabel,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                l10n.dashAnalyticsTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              _MiniSegmentToggle<_AnalyticsTab>(
                value: _analyticsTab,
                leftValue: _AnalyticsTab.categories,
                leftLabel: l10n.dashTabCategories,
                rightValue: _AnalyticsTab.sixMonth,
                rightLabel: l10n.dashTabSixMonth,
                onChanged: (next) {
                  setState(() {
                    _analyticsTab = next;
                    _touchedPieIndex = -1;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_analyticsTab == _AnalyticsTab.categories)
            _buildCategoryDonutView(context, vm, monthLabel, scheme)
          else
            _buildSixMonthBarView(context, vm),
        ],
      ),
    );
  }

  Widget _buildCategoryDonutView(
    BuildContext context,
    FinanceViewModel vm,
    String monthLabel,
    ColorScheme scheme,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final breakdown = _pieType == TransactionType.expense
        ? vm.expenseByCategory
        : vm.incomeByCategory;
    final total = _pieType == TransactionType.expense
        ? vm.totalExpense
        : vm.totalIncome;

    final entries = breakdown.entries
        .where((e) => e.value > 0)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sub-switch: Expense / Income
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.commonExpense),
              selected: _pieType == TransactionType.expense,
              onSelected: (_) {
                setState(() {
                  _pieType = TransactionType.expense;
                  _touchedPieIndex = -1;
                });
              },
            ),
            ChoiceChip(
              label: Text(l10n.commonIncome),
              selected: _pieType == TransactionType.income,
              onSelected: (_) {
                setState(() {
                  _pieType = TransactionType.income;
                  _touchedPieIndex = -1;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (entries.isEmpty || total <= 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
            child: Column(
              children: [
                Icon(
                  Icons.donut_large_rounded,
                  size: 40,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.dashNoDataInMonth(
                    _pieType.localizedLabel(l10n),
                    monthLabel,
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.dashAddDataHint(_pieType.localizedLabel(l10n)),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (widget.onOpenAdd != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: widget.onOpenAdd,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.dashAddRecord),
                  ),
                ],
              ],
            ),
          )
        else ...[
          // Donut Chart with interactive center readout
          Builder(
            builder: (context) {
              final safeTouched =
                  (_touchedPieIndex >= 0 && _touchedPieIndex < entries.length)
                      ? _touchedPieIndex
                      : -1;
              final activeEntry =
                  safeTouched >= 0 ? entries[safeTouched] : null;
              final activeCategory = activeEntry != null
                  ? vm.categoryById[activeEntry.key]
                  : null;
              final activePercent = activeEntry != null && total > 0
                  ? ((activeEntry.value / total) * 100).round()
                  : 100;

              return SizedBox(
                height: 210,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 56,
                        sectionsSpace: 2.5,
                        startDegreeOffset: -90,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (!event.isInterestedForInteractions) return;
                            final idx =
                                response?.touchedSection?.touchedSectionIndex;
                            if (idx == null ||
                                idx < 0 ||
                                idx >= entries.length) {
                              if (_touchedPieIndex != -1) {
                                setState(() => _touchedPieIndex = -1);
                              }
                              return;
                            }
                            if (_touchedPieIndex != idx) {
                              HapticFeedback.selectionClick();
                              setState(() => _touchedPieIndex = idx);
                            }
                          },
                        ),
                        sections: [
                          for (int i = 0; i < entries.length; i++)
                            PieChartSectionData(
                              value: entries[i].value,
                              color: vm.categoryById[entries[i].key]?.color ??
                                  Color(
                                    CategoryColorPalette.selectable[i %
                                        CategoryColorPalette.selectable.length],
                                  ),
                              radius: i == safeTouched ? 48 : 38,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    // Center dynamic summary
                    SizedBox(
                      width: 104,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            activeEntry != null
                                ? (activeCategory?.localizedName(l10n) ??
                                    l10n.commonOther)
                                : l10n.dashTotalType(
                                    _pieType.localizedLabel(l10n),
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              SpendWiseFormatters.formatMyr(
                                activeEntry?.value ?? total,
                              ),
                              style: SpendWiseTheme.tabular(
                                theme.textTheme.titleSmall!.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          if (activeEntry != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '$activePercent%',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: activeCategory?.color ?? scheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          // Interactive Category Legend
          for (int i = 0; i < entries.length; i++)
            _PieLegendRow(
              category: vm.categoryById[entries[i].key],
              fallbackColor: Color(
                CategoryColorPalette
                    .selectable[i % CategoryColorPalette.selectable.length],
              ),
              amount: entries[i].value,
              percent: total > 0 ? ((entries[i].value / total) * 100).round() : 0,
              isHighlighted: i == _touchedPieIndex,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _touchedPieIndex = _touchedPieIndex == i ? -1 : i;
                });
              },
            ),
        ],
      ],
    );
  }

  Widget _buildSixMonthBarView(BuildContext context, FinanceViewModel vm) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final trend = vm.sixMonthTrend;
    final incomeColor = SpendWiseStatus.onTrack.color(context);
    final expenseColor = SpendWiseStatus.overBudget.color(context);

    double maxAmount = 0;
    for (final pt in trend) {
      if (pt.income > maxAmount) maxAmount = pt.income;
      if (pt.expense > maxAmount) maxAmount = pt.expense;
    }
    final chartMaxY = maxAmount <= 0 ? 100.0 : (maxAmount * 1.25);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _ChartLegendDot(color: incomeColor, label: l10n.commonIncome),
            const SizedBox(width: 14),
            _ChartLegendDot(color: expenseColor, label: l10n.commonExpenses),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 210,
          child: BarChart(
            BarChartData(
              maxY: chartMaxY,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: chartMaxY / 4,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: chartMaxY / 4,
                    getTitlesWidget: (value, meta) {
                      if (value == meta.max) return const SizedBox.shrink();
                      final label = value >= 1000
                          ? '${(value / 1000).toStringAsFixed(1)}k'
                          : value.round().toString();
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          label,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, _) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= trend.length) {
                        return const SizedBox.shrink();
                      }
                      final isSelectedMonth =
                          trend[idx].monthKey == vm.selectedMonth;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          SpendWiseFormatters.formatShortMonthLabel(
                            trend[idx].monthKey,
                            localeCode: localeCode,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: isSelectedMonth
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelectedMonth
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => const Color(0xFF0F2922),
                  tooltipPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    if (groupIndex < 0 || groupIndex >= trend.length) {
                      return null;
                    }
                    final point = trend[groupIndex];
                    final kind =
                        rodIndex == 0 ? l10n.commonIncome : l10n.commonExpense;
                    final val = rodIndex == 0 ? point.income : point.expense;
                    final monthShort =
                        SpendWiseFormatters.formatShortMonthLabel(
                      point.monthKey,
                      localeCode: localeCode,
                    );
                    return BarTooltipItem(
                      '$monthShort $kind\n'
                      '${SpendWiseFormatters.formatMyr(val)}',
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  },
                ),
              ),
              barGroups: [
                for (int i = 0; i < trend.length; i++)
                  BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: trend[i].income,
                        width: 10,
                        color: incomeColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                      BarChartRodData(
                        toY: trend[i].expense,
                        width: 10,
                        color: expenseColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        if (maxAmount <= 0) ...[
          const SizedBox(height: 8),
          Text(
            l10n.dashBarHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final VoidCallback? onExpense;
  final VoidCallback? onReceipt;
  final VoidCallback? onBudget;
  final VoidCallback? onExport;

  const _QuickActionsRow({
    required this.onExpense,
    required this.onReceipt,
    required this.onBudget,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _QuickActionItem(
            icon: Icons.add_rounded,
            label: l10n.dashQuickExpense,
            color: SpendWiseTheme.brandTeal,
            onTap: onExpense,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionItem(
            icon: Icons.photo_camera_rounded,
            label: l10n.dashQuickReceipt,
            color: const Color(CategoryColorPalette.sapphire),
            onTap: onReceipt,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionItem(
            icon: Icons.pie_chart_rounded,
            label: l10n.dashQuickBudget,
            color: const Color(CategoryColorPalette.amber),
            onTap: onBudget,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionItem(
            icon: Icons.ios_share_rounded,
            label: l10n.dashQuickExport,
            color: const Color(CategoryColorPalette.violet),
            onTap: onExport,
          ),
        ),
      ],
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetAlertBanner extends StatelessWidget {
  final List<BudgetItem> alerts;
  final FinanceViewModel vm;
  final VoidCallback? onTap;

  const _BudgetAlertBanner({
    required this.alerts,
    required this.vm,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final hasOver =
        alerts.any((b) => vm.statusForBudget(b) == SpendWiseStatus.overBudget);
    final primaryStatus =
        hasOver ? SpendWiseStatus.overBudget : SpendWiseStatus.nearLimit;
    final tint = primaryStatus.color(context);

    final summaryNames = alerts.take(2).map((b) {
      final name = b.isOverall
          ? l10n.budgetsOverallTitle
          : (vm.categoryById[b.categoryId]?.localizedName(l10n) ??
              l10n.historyCategory);
      return '$name (${vm.percentForBudget(b)}%)';
    }).join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(SpendWiseTheme.cardRadius),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(SpendWiseTheme.cardRadius),
          border: Border.all(color: tint.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(primaryStatus.icon, color: tint, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        hasOver
                            ? l10n.dashBudgetExceeded
                            : l10n.dashBudgetApproaching,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tint,
                        ),
                      ),
                      StatusBadge.fromBudgetStatus(context, primaryStatus),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summaryNames,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: tint),
          ],
        ),
      ),
    );
  }
}

class _FreeAlertHintCard extends StatelessWidget {
  final int alertCount;
  final VoidCallback? onUpgrade;

  const _FreeAlertHintCard({
    required this.alertCount,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(SpendWiseTheme.controlRadius),
      onTap: onUpgrade,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: SpendWiseTheme.elevatedCard(
          context,
          radius: SpendWiseTheme.controlRadius,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: SpendWiseTheme.warmGold.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: SpendWiseTheme.warmGold,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                alertCount > 0
                    ? l10n.dashFreeAlertReached(alertCount)
                    : l10n.dashFreeAlertPromo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
            if (onUpgrade != null)
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyInsightsRow extends StatelessWidget {
  final String dailyAvg;
  final String savingsRate;
  final bool savingsRatePositive;
  final String topCategoryName;
  final Color topCategoryColor;

  const _MonthlyInsightsRow({
    required this.dailyAvg,
    required this.savingsRate,
    required this.savingsRatePositive,
    required this.topCategoryName,
    required this.topCategoryColor,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _InsightTile(
              icon: Icons.today_rounded,
              iconColor: SpendWiseTheme.brandTeal,
              label: l10n.dashDailyAvg,
              value: dailyAvg,
              isNumeric: true,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InsightTile(
              icon: Icons.trending_up_rounded,
              iconColor: savingsRatePositive
                  ? SpendWiseStatus.onTrack.color(context)
                  : SpendWiseStatus.overBudget.color(context),
              label: l10n.dashSavingsRate,
              value: savingsRate,
              isNumeric: true,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InsightTile(
              icon: Icons.local_fire_department_rounded,
              iconColor: topCategoryColor,
              label: l10n.dashTopCategory,
              value: topCategoryName,
              isNumeric: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool isNumeric;

  const _InsightTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.isNumeric,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: SpendWiseTheme.elevatedCard(
        context,
        radius: SpendWiseTheme.controlRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          if (isNumeric)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: SpendWiseTheme.tabular(
                  theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            )
          else
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniSegmentToggle<T> extends StatelessWidget {
  final T value;
  final T leftValue;
  final String leftLabel;
  final T rightValue;
  final String rightLabel;
  final ValueChanged<T> onChanged;

  const _MiniSegmentToggle({
    required this.value,
    required this.leftValue,
    required this.leftLabel,
    required this.rightValue,
    required this.rightLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget buildBtn(T itemValue, String label) {
      final selected = value == itemValue;
      return Flexible(
        child: InkWell(
          borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
          onTap: () => onChanged(itemValue),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark
            ? SpendWiseTheme.darkCanvas
            : const Color(0xFFEAF0EE),
        borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildBtn(leftValue, leftLabel),
          buildBtn(rightValue, rightLabel),
        ],
      ),
    );
  }
}

class _PieLegendRow extends StatelessWidget {
  final CategoryItem? category;
  final Color fallbackColor;
  final double amount;
  final int percent;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _PieLegendRow({
    required this.category,
    required this.fallbackColor,
    required this.amount,
    required this.percent,
    required this.isHighlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = category?.color ?? fallbackColor;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isHighlighted ? color.withValues(alpha: 0.10) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                category?.localizedName(context.l10n) ??
                    context.l10n.commonOther,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$percent%',
              style: SpendWiseTheme.tabular(
                theme.textTheme.labelMedium!.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              SpendWiseFormatters.formatMyr(amount),
              style: SpendWiseTheme.tabular(
                theme.textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _RecentTransactionRow extends StatelessWidget {
  final TransactionItem tx;
  final CategoryItem? category;
  final VoidCallback onTap;

  const _RecentTransactionRow({
    required this.tx,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.localizedName(l10n) ?? l10n.commonOther;
    final isIncome = tx.type == TransactionType.income;
    final title = tx.note.trim().isNotEmpty ? tx.note.trim() : catName;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(catIcon, color: catColor, size: 21),
                  ),
                  if (tx.hasReceipt)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.cardColor,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.receipt_rounded,
                          size: 10,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$catName · ${SpendWiseFormatters.formatShortDate(tx.date, localeCode: localeCode)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    SpendWiseFormatters.formatSignedMyr(tx.amount, tx.type),
                    style: SpendWiseTheme.tabular(
                      theme.textTheme.titleSmall!.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isIncome
                            ? SpendWiseStatus.onTrack.color(context)
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  if (tx.hasOriginalCurrency)
                    Text(
                      '${SpendWiseFormatters.formatMoney(tx.originalAmount!, currencyCode: tx.originalCurrency)} '
                      '${CurrencyCatalog.normalizeCode(tx.originalCurrency)}',
                      style: SpendWiseTheme.tabular(
                        theme.textTheme.labelSmall!.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
