import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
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

  const HistoryScreen({
    super.key,
    this.onEditTransaction,
    this.onPreviewReceipt,
    this.onOpenAdd,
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
    try {
      await vm.deleteTransaction(tx.id);
      HapticFeedback.lightImpact();
      if (!context.mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Deleted ${SpendWiseFormatters.formatSignedMyr(tx.amount, tx.type)}',
            ),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                vm.restoreTransaction(tx).catchError((Object e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text('Could not undo delete: $e')),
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
        ..showSnackBar(SnackBar(content: Text('Could not delete record: $e')));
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

  Future<void> _openCategoryFilterSheet(
    BuildContext context,
    FinanceViewModel vm,
  ) async {
    final selected = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text(
                  'Filter by Category',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.apps_rounded,
                    color: scheme.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'All Categories',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: vm.filterCategoryId == null
                    ? Icon(Icons.check_rounded, color: scheme.primary)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(''),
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
                    cat.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: vm.filterCategoryId == cat.id
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(cat.id),
                ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;
    vm.setFilterCategoryId(selected.isEmpty ? null : selected);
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
    final selectedCategory = vm.filterCategoryId != null
        ? vm.categoryById[vm.filterCategoryId!]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          if (vm.hasActiveHistoryFilters)
            TextButton(
              onPressed: () {
                _searchController.clear();
                vm.clearHistoryFilters();
              },
              child: const Text('Reset'),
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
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
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                // 1. Pill Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    onChanged: vm.setSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search notes, categories, or amounts...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: vm.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchController.clear();
                                vm.setSearchQuery('');
                              },
                              icon: const Icon(Icons.close_rounded, size: 20),
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          SpendWiseTheme.pillRadius,
                        ),
                        borderSide: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          SpendWiseTheme.pillRadius,
                        ),
                        borderSide: BorderSide(
                          color: scheme.outlineVariant.withValues(alpha: 0.7),
                        ),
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
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),

                // 2. Horizontal Filter Chip Strip
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(14) + 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: vm.filterType == null,
                        onSelected: (_) => vm.setFilterType(null),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Expenses'),
                        selected: vm.filterType == TransactionType.expense,
                        onSelected: (_) =>
                            vm.setFilterType(TransactionType.expense),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Income'),
                        selected: vm.filterType == TransactionType.income,
                        onSelected: (_) =>
                            vm.setFilterType(TransactionType.income),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: Icon(
                          vm.filterSelectedMonthOnly
                              ? Icons.calendar_today_rounded
                              : Icons.date_range_rounded,
                          size: 16,
                        ),
                        label: Text(
                          vm.filterSelectedMonthOnly
                              ? SpendWiseFormatters.formatMonthLabel(
                                  vm.selectedMonth,
                                )
                              : 'All Months',
                        ),
                        selected: vm.filterSelectedMonthOnly,
                        onSelected: (val) =>
                            vm.setFilterSelectedMonthOnly(val),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        avatar: const Icon(
                          Icons.receipt_long_rounded,
                          size: 16,
                        ),
                        label: const Text('With Receipt'),
                        selected: vm.filterWithReceiptOnly,
                        onSelected: (val) => vm.setFilterWithReceiptOnly(val),
                      ),
                      const SizedBox(width: 8),
                      InputChip(
                        avatar: selectedCategory != null
                            ? Icon(
                                selectedCategory.icon,
                                size: 16,
                                color: selectedCategory.color,
                              )
                            : const Icon(Icons.category_rounded, size: 16),
                        label: Text(selectedCategory?.name ?? 'Category'),
                        selected: selectedCategory != null,
                        onPressed: () => _openCategoryFilterSheet(context, vm),
                        onDeleted: selectedCategory != null
                            ? () => vm.setFilterCategoryId(null)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 2b. Compact Month Switcher when viewing a single month
                if (vm.filterSelectedMonthOnly) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: SpendWiseTheme.elevatedCard(
                        context,
                        radius: SpendWiseTheme.controlRadius,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            onPressed: vm.previousMonth,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              SpendWiseFormatters.formatMonthLabel(
                                vm.selectedMonth,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            onPressed: vm.nextMonth,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // 3. Filtered Summary Strip
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: SpendWiseTheme.elevatedCard(
                      context,
                      radius: SpendWiseTheme.controlRadius,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${filtered.length} '
                            '${filtered.length == 1 ? 'entry' : 'entries'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          SpendWiseFormatters.formatSignedNetMyr(filteredNet),
                          style: SpendWiseTheme.tabular(
                            theme.textTheme.titleSmall!.copyWith(
                              fontWeight: FontWeight.w800,
                              color: filteredNet >= 0
                                  ? SpendWiseStatus.onTrack.color(context)
                                  : SpendWiseStatus.overBudget.color(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // 4. Day-Grouped List or Empty State
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: vm.refreshAll,
                    child: filtered.isEmpty
                        ? SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                            child: vm.transactions.isEmpty
                                ? EmptyStateCard(
                                    icon: Icons.receipt_long_rounded,
                                    title: 'No transactions yet',
                                    subtitle:
                                        'Start logging your daily campus meals, '
                                        'transport, or allowance to build your history.',
                                    actionLabel: widget.onOpenAdd != null
                                        ? 'Record Transaction'
                                        : null,
                                    onAction: widget.onOpenAdd,
                                  )
                                : EmptyStateCard(
                                    icon: Icons.filter_alt_off_rounded,
                                    title: 'No matching entries',
                                    subtitle:
                                        'Try clearing search text or switching '
                                        'to All Months to see more records.',
                                    actionLabel: 'Clear Filters',
                                    onAction: () {
                                      _searchController.clear();
                                      vm.clearHistoryFilters();
                                      vm.setFilterSelectedMonthOnly(false);
                                    },
                                  ),
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                            itemCount: groups.length,
                          itemBuilder: (context, groupIndex) {
                            final group = groups[groupIndex];
                            final dayNet = _computeNet(group.items);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      4,
                                      4,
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
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w800,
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.name ?? 'Other';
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
              'Delete',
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
                        tx.hasReceipt ? '$catName · Receipt' : catName,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
