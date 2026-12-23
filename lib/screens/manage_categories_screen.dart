import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../theme/spendwise_theme.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/section_header.dart';

/// Category management screen separating the 7 protected default categories
/// (including `Other`) from user-created custom categories with icon/color
/// customization and atomic reassignment protection on delete.
class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    final defaults = vm.categories.where((c) => !c.isCustom).toList();
    final custom = vm.categories.where((c) => c.isCustom).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Categories'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategoryEditor(context, vm),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Category'),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: 'Default Categories (${defaults.length}, protected)',
                  ),
                  Text(
                    'Built-in categories including Other stay protected for '
                    'reliable cross-device sync and safe transaction reassignment.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: SpendWiseTheme.elevatedCard(context),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (int i = 0; i < defaults.length; i++) ...[
                          _CategoryRow(
                            category: defaults[i],
                            transactionCount:
                                vm.transactionCountForCategory(defaults[i].id),
                            isProtected: true,
                          ),
                          if (i < defaults.length - 1)
                            const Divider(indent: 68, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Custom Categories (${custom.length})',
                    actionLabel: '+ Add',
                    onAction: () => _openCategoryEditor(context, vm),
                  ),
                  if (custom.isEmpty)
                    EmptyStateCard(
                      icon: Icons.style_rounded,
                      title: 'No custom categories yet',
                      subtitle:
                          'Create categories like Coffee, Printing, or Club '
                          'Dues with your own icon and color.',
                      actionLabel: 'Create Category',
                      onAction: () => _openCategoryEditor(context, vm),
                    )
                  else
                    Container(
                      decoration: SpendWiseTheme.elevatedCard(context),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < custom.length; i++) ...[
                            _CategoryRow(
                              category: custom[i],
                              transactionCount:
                                  vm.transactionCountForCategory(custom[i].id),
                              isProtected: false,
                              onEdit: () => _openCategoryEditor(
                                context,
                                vm,
                                existing: custom[i],
                              ),
                              onDelete: () =>
                                  _confirmDeleteCategory(context, vm, custom[i]),
                            ),
                            if (i < custom.length - 1)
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
    );
  }

  Future<void> _openCategoryEditor(
    BuildContext context,
    FinanceViewModel vm, {
    CategoryItem? existing,
  }) async {
    final result = await showDialog<
        ({String name, int iconCode, int colorValue})>(
      context: context,
      builder: (_) => _CategoryEditorDialog(
        existing: existing,
        existingNames: vm.categories
            .where((c) => c.id != existing?.id)
            .map((c) => c.name.trim().toLowerCase())
            .toSet(),
      ),
    );
    if (result == null) return;

    try {
      await vm.saveCategory(
        id: existing?.id,
        name: result.name,
        iconCode: result.iconCode,
        colorValue: result.colorValue,
      );
      HapticFeedback.lightImpact();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Category "${result.name}" created.'
                  : 'Category "${result.name}" updated.',
            ),
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not save category: $e')));
    }
  }

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    FinanceViewModel vm,
    CategoryItem category,
  ) async {
    final count = vm.transactionCountForCategory(category.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          scrollable: true,
          title: Text('Delete "${category.name}"?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Linked transactions will move to Other and linked budgets '
                'will be removed.',
              ),
              if (count > 0) ...[
                const SizedBox(height: 10),
                Text(
                  '$count ${count == 1 ? 'transaction is' : 'transactions are'} '
                  'currently using this category.',
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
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

    await vm.deleteCustomCategory(category.id);
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Deleted "${category.name}". Linked entries moved to Other.',
          ),
        ),
      );
  }
}

class _CategoryRow extends StatelessWidget {
  final CategoryItem category;
  final int transactionCount;
  final bool isProtected;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _CategoryRow({
    required this.category,
    required this.transactionCount,
    required this.isProtected,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countText = transactionCount == 1
        ? '1 transaction'
        : '$transactionCount transactions';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: category.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(category.icon, color: category.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  countText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isProtected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Default',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            IconButton(
              tooltip: 'Edit ${category.name}',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              tooltip: 'Delete ${category.name}',
              color: scheme.error,
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryEditorDialog extends StatefulWidget {
  final CategoryItem? existing;
  final Set<String> existingNames;

  const _CategoryEditorDialog({
    required this.existing,
    required this.existingNames,
  });

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late int _selectedIcon;
  late int _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedIcon = widget.existing?.iconCode ?? CategoryIconCatalog.coffee;
    _selectedColor =
        widget.existing?.colorValue ?? CategoryColorPalette.emerald;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final previewColor = Color(_selectedColor);
    final previewName = _nameController.text.trim().isEmpty
        ? 'Category Preview'
        : _nameController.text.trim();

    return AlertDialog(
      scrollable: true,
      title: Text(widget.existing == null ? 'New Category' : 'Edit Category'),
      content: SizedBox(
        width: 340,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Live preview badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: previewColor.withValues(alpha: 0.14),
                    borderRadius:
                        BorderRadius.circular(SpendWiseTheme.pillRadius),
                    border: Border.all(
                      color: previewColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CategoryIconCatalog.resolve(_selectedIcon),
                        color: previewColor,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          previewName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: previewColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                maxLength: 28,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Category name',
                  hintText: 'e.g. Coffee, Printing, Club Dues',
                  counterText: '',
                ),
                validator: (raw) {
                  final trimmed = (raw ?? '').trim();
                  if (trimmed.isEmpty) return 'Please enter a category name.';
                  if (widget.existingNames.contains(trimmed.toLowerCase())) {
                    return 'A category with this name already exists.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Choose Icon (16)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final code in CategoryIconCatalog.selectableCodes)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedIcon = code),
                      child: Container(
                        width: SpendWiseTheme.minTouchTarget,
                        height: SpendWiseTheme.minTouchTarget,
                        decoration: BoxDecoration(
                          color: _selectedIcon == code
                              ? previewColor
                              : previewColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _selectedIcon == code
                                ? previewColor
                                : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          CategoryIconCatalog.resolve(code),
                          size: 20,
                          color: _selectedIcon == code
                              ? Colors.white
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Choose Color (12)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final colorVal in CategoryColorPalette.selectable)
                    Semantics(
                      button: true,
                      selected: _selectedColor == colorVal,
                      label: 'Select category color',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _selectedColor = colorVal),
                        child: SizedBox(
                          width: SpendWiseTheme.minTouchTarget,
                          height: SpendWiseTheme.minTouchTarget,
                          child: Center(
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Color(colorVal),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selectedColor == colorVal
                                      ? scheme.onSurface
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                              child: _selectedColor == colorVal
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop((
              name: _nameController.text.trim(),
              iconCode: _selectedIcon,
              colorValue: _selectedColor,
            ));
          },
          child: Text(widget.existing == null ? 'Create' : 'Save'),
        ),
      ],
    );
  }
}
