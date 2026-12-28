import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/category_item.dart';
import '../theme/spendwise_theme.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/ios_components.dart';
import '../widgets/section_header.dart';

/// Category management screen separating the 7 protected default categories
/// (including `Other`) from user-created custom categories with icon/color
/// customization and atomic reassignment protection on delete.
class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final vm = context.watch<FinanceViewModel>();
    final defaults = vm.categories.where((c) => !c.isCustom).toList();
    final custom = vm.categories.where((c) => c.isCustom).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.catsTitle),
        actions: [
          AppleHeaderIconButton(
            icon: Icons.add_rounded,
            tooltip: l10n.catsNewBtn,
            onPressed: () => _openCategoryEditor(context, vm),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: l10n.catsDefaultHeader(defaults.length),
                  ),
                  Text(
                    l10n.catsDefaultDesc,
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
                    title: l10n.catsCustomHeader(custom.length),
                    actionLabel: l10n.commonAddPlus,
                    onAction: () => _openCategoryEditor(context, vm),
                  ),
                  if (custom.isEmpty)
                    EmptyStateCard(
                      icon: Icons.style_rounded,
                      title: l10n.catsEmptyTitle,
                      subtitle: l10n.catsEmptySubtitle,
                      actionLabel: l10n.catsCreateBtn,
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
      final l10n = context.l10n;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? l10n.catsCreatedMsg(result.name)
                  : l10n.catsUpdatedMsg(result.name),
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

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    FinanceViewModel vm,
    CategoryItem category,
  ) async {
    final count = vm.transactionCountForCategory(category.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.catsDeleteTitle(category.name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.catsDeleteBody),
              if (count > 0) ...[
                const SizedBox(height: 10),
                Text(
                  l10n.catsDeleteCountNote(count),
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
      await vm.deleteCustomCategory(category.id);
      HapticFeedback.lightImpact();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.catsDeletedMsg(category.name)),
          ),
        );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(context.l10n.commonGenericError)),
        );
    }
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
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayName = category.localizedName(l10n);
    final countText = l10n.commonTransactionsCount(transactionCount);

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
                  displayName,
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
                    l10n.catsDefaultBadge,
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
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final previewColor = Color(_selectedColor);
    final previewName = _nameController.text.trim().isEmpty
        ? l10n.catsPreviewDefault
        : _nameController.text.trim();

    return AlertDialog(
      scrollable: true,
      title: Text(widget.existing == null ? l10n.catsNewBtn : l10n.catsEditBtn),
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
                decoration: InputDecoration(
                  labelText: l10n.catsNameLabel,
                  hintText: l10n.catsNameHint,
                  counterText: '',
                ),
                validator: (raw) {
                  final trimmed = (raw ?? '').trim();
                  if (trimmed.isEmpty) return l10n.catsNameEmpty;
                  if (widget.existingNames.contains(trimmed.toLowerCase())) {
                    return l10n.catsNameDuplicate;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                l10n.catsChooseIcon,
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
                l10n.catsChooseColor,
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
          child: Text(l10n.commonCancel),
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
          child: Text(widget.existing == null ? l10n.commonCreate : l10n.commonSave),
        ),
      ],
    );
  }
}
