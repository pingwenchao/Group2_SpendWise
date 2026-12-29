import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/transaction_item.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ios_components.dart';
import '../widgets/transaction_detail_sheet.dart';
import 'add_transaction_screen.dart';

/// Chronological transaction history screen featuring:
/// - Pill search bar matching notes, category names, and amounts
/// - Filter chips (`All/Expenses/Income`, `Selected Month/All Months`,
///   `With Receipt`, and Category selector)
/// - Filtered entry count + net MYR summary strip
/// - Day-grouped sections (`Today`, `Yesterday`, `20 Dec 2026`)
/// - Swipe-to-delete with instant SnackBar `Undo` restoration
class HistoryScreen extends StatefulWidget {
  final void Function(TransactionItem tx)? onEditTransaction;
  final void Function(TransactionItem tx)? onPreviewReceipt;
  final VoidCallback? onOpenAdd;
  final VoidCallback? onOpenExport;

  const HistoryScreen({
    super.key,
    this.onEditTransaction,
    this.onPreviewReceipt,
    this.onOpenAdd,
    this.onOpenExport,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  Future<void> _openFilterSheet(
    BuildContext context,
    FinanceViewModel vm,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return ListenableBuilder(
          listenable: vm,
          builder: (_, _) {
            final l10n = sheetCtx.l10n;
            final localeCode = Localizations.localeOf(sheetCtx).languageCode;
            final scheme = Theme.of(sheetCtx).colorScheme;
            final theme = Theme.of(sheetCtx);
            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.78,
                ),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.historyFiltersTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (vm.hasActiveHistoryFilters ||
                            !vm.filterSelectedMonthOnly)
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              vm.clearHistoryFilters();
                              vm.setFilterSelectedMonthOnly(true);
                            },
                            child: Text(l10n.commonReset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.historyTimeScope,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppleSegmentedControl<bool>(
                      value: vm.filterSelectedMonthOnly,
                      segments: [
                        (
                          value: true,
                          label: SpendWiseFormatters.formatMonthLabel(
                            vm.selectedMonth,
                            localeCode: localeCode,
                          ),
                        ),
                        (value: false, label: l10n.historyAllMonths),
                      ],
                      onChanged: vm.setFilterSelectedMonthOnly,
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const AppleSettingsIconBadge(
                        icon: Icons.receipt_long_rounded,
                        color: SpendWiseTheme.brandTeal,
                      ),
                      title: Text(
                        l10n.historyWithReceipt,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      value: vm.filterWithReceiptOnly,
                      onChanged: vm.setFilterWithReceiptOnly,
                    ),
                    const Divider(height: 20),
                    Text(
                      l10n.historyFilterByCategory,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: SpendWiseTheme.mintSoft(sheetCtx),
                        child: Icon(
                          Icons.apps_rounded,
                          color: scheme.primary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        l10n.historyAllCategories,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: vm.filterCategoryId == null
                          ? Icon(Icons.check_rounded, color: scheme.primary)
                          : null,
                      onTap: () => vm.setFilterCategoryId(null),
                    ),
                    for (final cat in vm.categories)
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: cat.color.withValues(alpha: 0.14),
                          child: Icon(cat.icon, color: cat.color, size: 20),
                        ),
                        title: Text(
                          cat.localizedName(l10n),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        trailing: vm.filterCategoryId == cat.id
                            ? Icon(Icons.check_rounded, color: scheme.primary)
                            : null,
                        onTap: () => vm.setFilterCategoryId(cat.id),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<_DayGroup> _groupByDay(List<TransactionItem> items) {
    final groups = <DateTime, List<TransactionItem>>{};
    for (final tx in items) {
      final dayKey = DateTime(tx.date.year, tx.date.month, tx.date.day);
      groups.putIfAbsent(dayKey, () => []).add(tx);
    }
    final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final day in sortedDays) _DayGroup(day: day, items: groups[day]!),
    ];
  }

  double _computeNet(List<TransactionItem> items) {
    int sen = 0;
    for (final tx in items) {
      final val = (tx.amount * 100).round();
      sen += tx.type == TransactionType.income ? val : -val;
    }
    return sen / 100.0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final vm = context.watch<FinanceViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Keep text controller synced when filters are cleared externally.
    if (_searchController.text != vm.searchQuery) {
      _searchController.value = TextEditingValue(
        text: vm.searchQuery,
        selection: TextSelection.collapsed(offset: vm.searchQuery.length),
      );
    }

    final filtered = vm.filteredHistoryTransactions;
    final groups = _groupByDay(filtered);
    final filteredNet = _computeNet(filtered);
    final hasExtraFilter = vm.filterWithReceiptOnly ||
        vm.filterCategoryId != null ||
        !vm.filterSelectedMonthOnly;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.historyTitle),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: widget.onOpenExport != null ? 8 : 16),
            child: vm.filterSelectedMonthOnly
                ? Container(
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
                            width: 30,
                            height: 34,
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(30, 34),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            size: 18,
                            color: scheme.primary,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 112),
                          child: Text(
                            SpendWiseFormatters.formatMonthLabel(
                              vm.selectedMonth,
                              localeCode: localeCode,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.commonNextMonth,
                          onPressed: vm.nextMonth,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 30,
                            height: 34,
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(30, 34),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                  )
                : TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: SpendWiseTheme.mintSoft(context),
                      foregroundColor: scheme.primary,
                      minimumSize: const Size(48, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => vm.setFilterSelectedMonthOnly(true),
                    child: Text(
                      l10n.historyAllMonths,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
          ),
          if (widget.onOpenExport != null)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: AppleHeaderIconButton(
                icon: Icons.ios_share_rounded,
                tooltip: l10n.dashQuickExport,
                onPressed: widget.onOpenExport!,
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (vm.isLoading && vm.transactions.isEmpty)
                  const LinearProgressIndicator(),
                if (vm.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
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
                  ),
                // 1. Single-row Borderless Search Bar + Filter Funnel Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SpendWiseTheme.pageHorizontalPadding,
                    4,
                    SpendWiseTheme.pageHorizontalPadding,
                    10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: vm.setSearchQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: l10n.historySearchHint,
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                            suffixIcon: vm.searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: l10n.historyClearSearch,
                                    onPressed: () {
                                      _searchController.clear();
                                      vm.setSearchQuery('');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  )
                                : null,
                            filled: true,
                            fillColor: SpendWiseTheme.tonalFill(context),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                SpendWiseTheme.pillRadius,
                              ),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                SpendWiseTheme.pillRadius,
                              ),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                SpendWiseTheme.pillRadius,
                              ),
                              borderSide: BorderSide(
                                color: scheme.primary,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AppleHeaderIconButton(
                            icon: Icons.tune_rounded,
                            tooltip: l10n.historyFiltersTitle,
                            onPressed: () => _openFilterSheet(context, vm),
                          ),
                          if (hasExtraFilter)
                            Positioned(
                              right: 5,
                              top: 7,
                              child: IgnorePointer(
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Compact 3-Segment Control + Right-Aligned Net Total
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpendWiseTheme.pageHorizontalPadding,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: AppleSegmentedControl<TransactionType?>(
                          height: 36,
                          value: vm.filterType,
                          segments: [
                            (value: null, label: l10n.commonAll),
                            (
                              value: TransactionType.expense,
                              label: l10n.commonExpenses,
                            ),
                            (
                              value: TransactionType.income,
                              label: l10n.commonIncome,
                            ),
                          ],
                          onChanged: vm.setFilterType,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                SpendWiseFormatters.formatSignedNetMyr(
                                  filteredNet,
                                ),
                                maxLines: 1,
                                style: SpendWiseTheme.tabular(
                                  theme.textTheme.labelLarge!.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: filteredNet >= 0
                                        ? SpendWiseStatus.onTrack.color(context)
                                        : SpendWiseStatus.overBudget
                                            .color(context),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              l10n.commonEntriesCount(filtered.length),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 4. Day-Grouped List or Empty State
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: vm.refreshAll,
                    child: filtered.isEmpty
                        ? SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              SpendWiseTheme.pageHorizontalPadding,
                              16,
                              SpendWiseTheme.pageHorizontalPadding,
                              32,
                            ),
                            child: vm.transactions.isEmpty
                                ? EmptyStateCard(
                                    icon: Icons.receipt_long_rounded,
                                    title: l10n.historyEmptyTitle,
                                    subtitle: l10n.historyEmptySubtitle,
                                    actionLabel: widget.onOpenAdd != null
                                        ? l10n.historyRecordTx
                                        : null,
                                    onAction: widget.onOpenAdd,
                                  )
                                : EmptyStateCard(
                                    icon: Icons.filter_alt_off_rounded,
                                    title: l10n.historyNoMatchTitle,
                                    subtitle: l10n.historyNoMatchSubtitle,
                                    actionLabel: l10n.historyClearFilters,
                                    onAction: () {
                                      _searchController.clear();
                                      vm.clearHistoryFilters();
                                      vm.setFilterSelectedMonthOnly(false);
                                    },
                                  ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              SpendWiseTheme.pageHorizontalPadding,
                              4,
                              SpendWiseTheme.pageHorizontalPadding,
                              28,
                            ),
                            itemCount: groups.length,
                          itemBuilder: (context, groupIndex) {
                            final group = groups[groupIndex];
                            final dayNet = _computeNet(group.items);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      4,
                                      6,
                                      4,
                                      8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            SpendWiseFormatters
                                                .formatDayGroupHeader(
                                              group.day,
                                              localeCode: localeCode,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              fontSize: 13,
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          SpendWiseFormatters
                                              .formatSignedNetMyr(dayNet),
                                          style: SpendWiseTheme.tabular(
                                            theme.textTheme.labelLarge!
                                                .copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    decoration:
                                        SpendWiseTheme.elevatedCard(context),
                                    clipBehavior: Clip.antiAlias,
                                    child: Column(
                                      children: [
                                        for (int i = 0;
                                            i < group.items.length;
                                            i++) ...[
                                          _HistoryTransactionTile(
                                            tx: group.items[i],
                                            category: vm.categoryById[
                                                group.items[i].categoryId],
                                            onTap: () {
                                              final tx = group.items[i];
                                              TransactionDetailSheet.show(
                                                context,
                                                transaction: tx,
                                                category: vm.categoryById[
                                                    tx.categoryId],
                                                onEdit: () =>
                                                    _openEdit(context, tx),
                                                onDelete: () => _deleteWithUndo(
                                                  context,
                                                  vm,
                                                  tx,
                                                ),
                                                onPreviewReceipt:
                                                    widget.onPreviewReceipt !=
                                                            null
                                                        ? () => widget
                                                            .onPreviewReceipt!(
                                                            tx,
                                                          )
                                                        : null,
                                              );
                                            },
                                            onDismissed: () => _deleteWithUndo(
                                              context,
                                              vm,
                                              group.items[i],
                                            ),
                                          ),
                                          if (i < group.items.length - 1)
                                            const Divider(
                                              indent: 68,
                                              endIndent: 16,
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
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayGroup {
  final DateTime day;
  final List<TransactionItem> items;

  const _DayGroup({required this.day, required this.items});
}

class _HistoryTransactionTile extends StatelessWidget {
  final TransactionItem tx;
  final CategoryItem? category;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  const _HistoryTransactionTile({
    required this.tx,
    required this.category,
    required this.onTap,
    required this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.localizedName(l10n) ?? l10n.commonOther;
    final isIncome = tx.type == TransactionType.income;
    final title = tx.note.trim().isNotEmpty ? tx.note.trim() : catName;

    return Dismissible(
      key: ValueKey('history_tx_${tx.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: scheme.error,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, color: scheme.onError),
            const SizedBox(width: 6),
            Text(
              l10n.commonDelete,
              style: TextStyle(
                color: scheme.onError,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      child: Material(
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
                        tx.hasReceipt
                            ? '$catName · ${l10n.historyReceiptTag}'
                            : catName,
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
      ),
    );
  }
}
