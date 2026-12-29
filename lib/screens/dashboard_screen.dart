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
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import '../widgets/transaction_detail_sheet.dart';
import 'add_transaction_screen.dart';

/// Decluttered Emerald Fintech Home Dashboard displaying 5 clean blocks:
/// 1. Emerald gradient Hero wallet card with month switcher & optional TTS button
/// 2. 4 circular quick action shortcuts (Expense, Receipt, Split Bill, Budget)
/// 3. At most 1 smart alert strip (Recurring due OR Budget alert)
/// 4. Integrated Insights + interactive `fl_chart` Analytics card w/ Health pill
/// 5. Recent Transactions list (up to 5 entries) with detail bottom sheet
class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenAdd;
  final VoidCallback? onOpenAddWithReceipt;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenExport;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenProUpgrade;
  final VoidCallback? onOpenAiAssistant;
  final ValueChanged<String>? onAiQuickLogText;
  final VoidCallback? onAiScanReceipt;
  final VoidCallback? onOpenBillSplitter;
  final VoidCallback? onOpenRecurringBills;
  final VoidCallback? onOpenFinancialHealth;
  final VoidCallback? onOpenFamilyGroups;
  final int pendingGroupBadgeCount;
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
    this.onAiQuickLogText,
    this.onAiScanReceipt,
    this.onOpenBillSplitter,
    this.onOpenRecurringBills,
    this.onOpenFinancialHealth,
    this.onOpenFamilyGroups,
    this.pendingGroupBadgeCount = 0,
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
  bool _chartsExpanded = false;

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
    final recent = vm.recentMonthTransactions.take(5).toList(growable: false);

    final overallBudget = vm.overallBudget;
    final statusLabel = overallBudget != null
        ? '${vm.statusForBudget(overallBudget).localizedLabel(l10n)} (${vm.percentForBudget(overallBudget)}%)'
        : (vm.totalIncome > 0 && vm.totalExpense > vm.totalIncome
            ? l10n.heroExceedsIncome
            : l10n.statusOnTrack);

    final planBadgeLabel = (widget.isPro || widget.planTier != PlanTier.free)
        ? (widget.planTier == PlanTier.ultra ? PlanTier.ultra : PlanTier.pro)
            .localizedBadge(l10n)
        : null;

    return DecoratedBox(
      decoration: SpendWiseTheme.topMistDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          titleSpacing: SpendWiseTheme.pageHorizontalPadding,
          title: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SpendWiseBrandMark(size: 28, borderRadius: 9),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'SpendWise',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (widget.onOpenAiAssistant != null) ...[
              AppleHeaderIconButton(
                icon: Icons.auto_awesome_rounded,
                tooltip: l10n.aiTitle,
                onPressed: widget.onOpenAiAssistant!,
                iconColor: scheme.primary,
              ),
              const SizedBox(width: 6),
            ],
            if (widget.onOpenFamilyGroups != null)
              AppleHeaderIconButton(
                icon: Icons.group_rounded,
                tooltip: l10n.profileFamilyPlaceholderTitle,
                badgeCount: widget.pendingGroupBadgeCount,
                onPressed: widget.onOpenFamilyGroups!,
              ),
            const SizedBox(width: 14),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: vm.refreshAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                SpendWiseTheme.pageHorizontalPadding,
                6,
                SpendWiseTheme.pageHorizontalPadding,
                28,
              ),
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
                    // 1. Apple Card / Wise Obsidian-Emerald Hero Wallet Card
                    HeroBalanceCard(
                      monthLabel: monthLabel,
                      netBalanceText:
                          SpendWiseFormatters.formatMyr(vm.netBalance),
                      netBalanceValue: vm.netBalance,
                      currencyCode: SpendWiseFormatters.activeCurrencyCode,
                      incomeText:
                          SpendWiseFormatters.formatMyr(vm.totalIncome),
                      expenseText:
                          SpendWiseFormatters.formatMyr(vm.totalExpense),
                      budgetProgress: vm.overallBudgetProgress,
                      status: vm.overallBudgetStatus,
                      statusLabel: statusLabel,
                      planBadgeLabel: planBadgeLabel,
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
                    const SizedBox(height: 20),

                    // 2. C-position AI Quick-Log Card + compact 2-pill tool row
                    _AiQuickLogHeroCard(
                      onSubmitText: widget.onAiQuickLogText ??
                          ((_) => widget.onOpenAdd?.call()),
                      onScanReceipt: widget.onAiScanReceipt ??
                          widget.onOpenAddWithReceipt ??
                          widget.onOpenAdd,
                      onAskAdvisor: widget.onOpenAiAssistant,
                    ),
                    if (widget.onOpenBillSplitter != null ||
                        widget.onOpenRecurringBills != null) ...[
                      const SizedBox(height: 12),
                      _CompactToolsRow(
                        onSplitBill: widget.onOpenBillSplitter,
                        onRecurring: widget.onOpenRecurringBills,
                        dueRecurringCount: vm.upcomingDueRules.length,
                      ),
                    ],
                    const SizedBox(height: 18),

                    // 3. Single Unified Smart Alert Strip (at most 1 banner)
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
                      const SizedBox(height: 14),
                    ] else if (widget.isPro && alerts.isNotEmpty) ...[
                      _BudgetAlertBanner(
                        alerts: alerts,
                        vm: vm,
                        onTap: widget.onOpenBudgets,
                      ),
                      const SizedBox(height: 14),
                    ] else if (!widget.isPro && alerts.isNotEmpty) ...[
                      _FreeAlertHintCard(
                        alertCount: alerts.length,
                        onUpgrade: widget.onOpenProUpgrade,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 4. Integrated Insights + Interactive fl_chart Analytics Card
                    _buildAnalyticsCard(context, vm, monthLabel),
                    const SizedBox(height: 20),

                    // 5. Recent Transactions (max 5)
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
    final report = widget.onOpenFinancialHealth != null
        ? FinancialHealthService.evaluateFromViewModel(
            vm,
            currencyCode: SpendWiseFormatters.activeCurrencyCode,
          )
        : null;
    final scoreColor = report == null
        ? scheme.primary
        : (report.totalScore >= 70
            ? SpendWiseStatus.onTrack.color(context)
            : (report.totalScore >= 50
                ? SpendWiseStatus.nearLimit.color(context)
                : SpendWiseStatus.overBudget.color(context)));

    final expenseEntries = vm.expenseByCategory.entries
        .where((e) => e.value > 0)
        .toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    final topBars = expenseEntries.take(3).toList(growable: false);
    final totalExp = vm.totalExpense;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      l10n.dashAnalyticsTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (report != null)
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: widget.onOpenFinancialHealth,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scoreColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.dashHealthPill(report.totalScore),
                            style: SpendWiseTheme.tabular(
                              theme.textTheme.labelSmall!.copyWith(
                                color: scoreColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _chartsExpanded = !_chartsExpanded);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _chartsExpanded
                            ? l10n.dashCollapseCharts
                            : l10n.dashExpandCharts,
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        _chartsExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.chevron_right_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: SpendWiseTheme.tonalFill(context).withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(SpendWiseTheme.controlRadius),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _CompactMetric(
                    label: l10n.dashDailyAvg,
                    value: SpendWiseFormatters.formatMyr(vm.dailyAverageExpense),
                  ),
                ),
                Expanded(
                  child: _CompactMetric(
                    label: l10n.dashSavingsRate,
                    value: '${vm.savingsRatePercent}%',
                    valueColor: vm.savingsRatePercent >= 0
                        ? SpendWiseStatus.onTrack.color(context)
                        : SpendWiseStatus.overBudget.color(context),
                  ),
                ),
                Expanded(
                  child: _CompactMetric(
                    label: l10n.dashTopCategory,
                    value: vm.topExpenseCategory?.category.localizedName(l10n) ??
                        l10n.commonNone,
                    isNumeric: false,
                  ),
                ),
              ],
            ),
          ),
          if (topBars.isNotEmpty && totalExp > 0) ...[
            const SizedBox(height: 12),
            for (int i = 0; i < topBars.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              Builder(
                builder: (_) {
                  final cat = vm.categoryById[topBars[i].key];
                  final ratio = (topBars[i].value / totalExp).clamp(0.0, 1.0);
                  final pct = (ratio * 100).round();
                  final barColor = cat?.color ??
                      Color(
                        CategoryColorPalette.selectable[
                            i % CategoryColorPalette.selectable.length],
                      );
                  return Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(
                          cat?.localizedName(l10n) ?? l10n.commonOther,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 6,
                            color: SpendWiseTheme.tonalFill(context),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: ratio,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '$pct%',
                          textAlign: TextAlign.right,
                          style: SpendWiseTheme.tabular(
                            theme.textTheme.labelSmall!.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _chartsExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _MiniSegmentToggle<_AnalyticsTab>(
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
                  ),
                  const SizedBox(height: 14),
                  if (_analyticsTab == _AnalyticsTab.categories)
                    _buildCategoryDonutView(context, vm, monthLabel, scheme)
                  else
                    _buildSixMonthBarView(context, vm),
                ],
              ),
            ),
          ),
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

class _AiQuickLogHeroCard extends StatefulWidget {
  final ValueChanged<String> onSubmitText;
  final VoidCallback? onScanReceipt;
  final VoidCallback? onAskAdvisor;

  const _AiQuickLogHeroCard({
    required this.onSubmitText,
    this.onScanReceipt,
    this.onAskAdvisor,
  });

  @override
  State<_AiQuickLogHeroCard> createState() => _AiQuickLogHeroCardState();
}

class _AiQuickLogHeroCardState extends State<_AiQuickLogHeroCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    _controller.clear();
    FocusScope.of(context).unfocus();
    widget.onSubmitText(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: SpendWiseTheme.aiStageCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: SpendWiseTheme.mintSoft(context),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.dashAiQuickTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: SpendWiseTheme.mintSoft(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Gemini',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: l10n.dashAiQuickHint,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: theme.brightness == Brightness.dark
                        ? SpendWiseTheme.darkTonalFill
                        : Colors.white.withValues(alpha: 0.92),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(
                        color: scheme.primary.withValues(alpha: 0.16),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(
                        color: scheme.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MintGradientButton(
                height: 42,
                borderRadius: 13,
                onPressed: _submit,
                child: Text(
                  l10n.dashAiQuickBtn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (widget.onScanReceipt != null || widget.onAskAdvisor != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.onScanReceipt != null)
                  Expanded(
                    child: _AiActionPill(
                      icon: Icons.document_scanner_rounded,
                      label: l10n.dashAiSnapReceipt,
                      onTap: widget.onScanReceipt!,
                    ),
                  ),
                if (widget.onScanReceipt != null && widget.onAskAdvisor != null)
                  const SizedBox(width: 8),
                if (widget.onAskAdvisor != null)
                  Expanded(
                    child: _AiActionPill(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: l10n.dashAiAskAdvisor,
                      onTap: widget.onAskAdvisor!,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AiActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _AiActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: isDark
          ? SpendWiseTheme.darkTonalFill
          : Colors.white.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.primary.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: scheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactToolsRow extends StatelessWidget {
  final VoidCallback? onSplitBill;
  final VoidCallback? onRecurring;
  final int dueRecurringCount;

  const _CompactToolsRow({
    this.onSplitBill,
    this.onRecurring,
    this.dueRecurringCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        if (onSplitBill != null)
          Expanded(
            child: _CompactToolPill(
              icon: Icons.receipt_long_rounded,
              iconColor: const Color(0xFF2563EB),
              label: l10n.dashQuickSplit,
              onTap: onSplitBill!,
            ),
          ),
        if (onSplitBill != null && onRecurring != null)
          const SizedBox(width: 10),
        if (onRecurring != null)
          Expanded(
            child: _CompactToolPill(
              icon: Icons.event_repeat_rounded,
              iconColor: SpendWiseTheme.brandTeal,
              label: l10n.recurringTitle,
              badgeCount: dueRecurringCount,
              onTap: onRecurring!,
            ),
          ),
      ],
    );
  }
}

class _CompactToolPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int badgeCount;
  final VoidCallback onTap;

  const _CompactToolPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: SpendWiseTheme.elevatedCard(context, radius: 16),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                if (badgeCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: SpendWiseStatus.nearLimit
                          .color(context)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: TextStyle(
                        color: SpendWiseStatus.nearLimit.color(context),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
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

class _CompactMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isNumeric;

  const _CompactMetric({
    required this.label,
    required this.value,
    this.valueColor,
    this.isNumeric = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final style = theme.textTheme.titleSmall!.copyWith(
      fontWeight: FontWeight.w800,
      fontSize: 13,
      color: valueColor ?? scheme.onSurface,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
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
            child: Text(
              value,
              maxLines: 1,
              style: SpendWiseTheme.tabular(style),
            ),
          )
        else
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
      ],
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
    final thumbColor = isDark ? const Color(0xFF3A3A3C) : Colors.white;

    Widget buildBtn(T itemValue, String label) {
      final selected = value == itemValue;
      return Flexible(
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged(itemValue);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? thumbColor : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              boxShadow: selected && !isDark ? SpendWiseTheme.thumbShadow : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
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
        color: SpendWiseTheme.tonalFill(context),
        borderRadius: BorderRadius.circular(11),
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


