import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import 'manage_categories_screen.dart';

/// Lightweight receipt payload returned by optional camera/gallery callbacks,
/// keeping [AddTransactionScreen] decoupled from unmerged peer branches.
class ReceiptAttachmentData {
  final String? fileName;
  final String? thumbBase64;
  final int? fileSizeBytes;
  final String? message;
  final bool isError;

  const ReceiptAttachmentData({
    this.fileName,
    this.thumbBase64,
    this.fileSizeBytes,
    this.message,
    this.isError = false,
  });

  bool get hasAttachment =>
      (fileName != null && fileName!.trim().isNotEmpty) ||
      (thumbBase64 != null && thumbBase64!.trim().isNotEmpty);
}

/// Fast 3-second MYR transaction entry & edit screen featuring:
/// - Pill `Expense / Income` toggle
/// - Large centered tabular MYR amount input + `+5/+10/+20/+50` quick chips
/// - 4-column colored circular category grid + Manage link
/// - Date picker, optional note, and receipt camera/gallery callback slot
class AddTransactionScreen extends StatefulWidget {
  final TransactionItem? initialTransaction;
  final bool autoTriggerCamera;
  final Future<ReceiptAttachmentData?> Function()? onCaptureReceipt;
  final Future<ReceiptAttachmentData?> Function()? onPickGallery;
  final void Function(String? receiptFile, String? thumbBase64)?
      onPreviewReceipt;
  final Future<void> Function(String fileName)? onDeleteOrphanReceipt;
  final Future<void> Function(TransactionItem saved)? onAfterSaveBudgetCheck;
  final VoidCallback? onSaved;

  const AddTransactionScreen({
    super.key,
    this.initialTransaction,
    this.autoTriggerCamera = false,
    this.onCaptureReceipt,
    this.onPickGallery,
    this.onPreviewReceipt,
    this.onDeleteOrphanReceipt,
    this.onAfterSaveBudgetCheck,
    this.onSaved,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  static const List<int> _quickAmounts = [5, 10, 20, 50];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  String? _selectedCategoryId;
  late DateTime _selectedDate;
  String? _receiptFile;
  String? _receiptThumbBase64;
  int? _receiptSizeBytes;
  late final String? _originalReceiptFile;
  final List<String> _capturedSessionFiles = [];
  bool _didSave = false;
  bool _isSaving = false;
  bool _isPickingReceipt = false;

  bool get _isEditing => widget.initialTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    _type = tx?.type ?? TransactionType.expense;
    _selectedCategoryId = tx?.categoryId;
    _selectedDate = tx?.date ?? DateTime.now();
    _receiptFile = tx?.receiptFile;
    _originalReceiptFile = tx?.receiptFile;
    _receiptThumbBase64 = tx?.receiptThumbBase64;
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toStringAsFixed(2) : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');

    if (widget.autoTriggerCamera && widget.onCaptureReceipt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleReceiptPick(fromCamera: true);
      });
    }
  }

  @override
  void dispose() {
    if (!_didSave && widget.onDeleteOrphanReceipt != null) {
      for (final fileName in _capturedSessionFiles) {
        if (fileName != _originalReceiptFile) {
          widget.onDeleteOrphanReceipt!(fileName);
        }
      }
    }
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _resolveDefaultCategoryId(List<CategoryItem> categories) {
    if (categories.isEmpty) return null;
    if (_selectedCategoryId != null &&
        categories.any((c) => c.id == _selectedCategoryId)) {
      return _selectedCategoryId;
    }
    final preferredName =
        _type == TransactionType.income ? 'allowance' : 'food';
    for (final cat in categories) {
      if (cat.name.toLowerCase() == preferredName) return cat.id;
    }
    return categories.first.id;
  }

  void _addQuickAmount(int delta) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final next = (current + delta).clamp(0.0, FinanceViewModel.maxTransactionAmount);
    _amountController.text = next == next.truncateToDouble()
        ? next.toInt().toString()
        : next.toStringAsFixed(2);
    _amountController.selection = TextSelection.collapsed(
      offset: _amountController.text.length,
    );
    setState(() {});
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _handleReceiptPick({required bool fromCamera}) async {
    if (_isPickingReceipt) return;
    final callback =
        fromCamera ? widget.onCaptureReceipt : widget.onPickGallery;

    if (callback == null) {
      _showSnack(
        fromCamera
            ? 'Camera capture connects during app integration. You can still '
                'save this transaction without a photo.'
            : 'Gallery picker connects during app integration. You can still '
                'save this transaction without a photo.',
      );
      return;
    }

    setState(() => _isPickingReceipt = true);
    try {
      final result = await callback();
      if (!mounted) return;
      if (result == null) return;

      if (result.hasAttachment) {
        final newFile = result.fileName;
        if (newFile != null && newFile.trim().isNotEmpty) {
          _capturedSessionFiles.add(newFile.trim());
        }
        setState(() {
          _receiptFile = result.fileName;
          _receiptThumbBase64 = result.thumbBase64;
          _receiptSizeBytes = result.fileSizeBytes;
        });
        HapticFeedback.lightImpact();
        if (result.message != null && result.message!.isNotEmpty) {
          _showSnack(result.message!);
        }
      } else if (result.message != null && result.message!.isNotEmpty) {
        _showSnack(result.message!);
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Could not attach receipt: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingReceipt = false);
      }
    }
  }

  Future<void> _handleSave(FinanceViewModel vm) async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      _showSnack('Please enter a valid positive MYR amount.');
      return;
    }

    final categoryId = _resolveDefaultCategoryId(vm.categories);
    if (categoryId == null) {
      _showSnack('Please select a category.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final saved = await vm.saveTransaction(
        id: widget.initialTransaction?.id,
        type: _type,
        amount: amount,
        categoryId: categoryId,
        date: _selectedDate,
        note: _noteController.text.trim(),
        receiptFile: _receiptFile,
        receiptThumbBase64: _receiptThumbBase64,
      );

      _didSave = true;
      if (widget.onDeleteOrphanReceipt != null) {
        for (final fileName in _capturedSessionFiles) {
          if (fileName != _receiptFile) {
            await widget.onDeleteOrphanReceipt!(fileName);
          }
        }
        if (_isEditing &&
            _originalReceiptFile != null &&
            _originalReceiptFile != _receiptFile) {
          await widget.onDeleteOrphanReceipt!(_originalReceiptFile);
        }
      }
      _capturedSessionFiles.clear();

      HapticFeedback.mediumImpact();
      if (!mounted) return;

      if (widget.onAfterSaveBudgetCheck != null) {
        await widget.onAfterSaveBudgetCheck!(saved);
        if (!mounted) return;
      }

      if (_isEditing && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(saved);
        return;
      }

      // Reset inputs & orphan tracking for rapid sequential logging inside Tab 2.
      _amountController.clear();
      _noteController.clear();
      _didSave = false;
      setState(() {
        _receiptFile = null;
        _receiptThumbBase64 = null;
        _receiptSizeBytes = null;
        _selectedDate = DateTime.now();
      });

      _showSnack(
        '${_type == TransactionType.income ? 'Income' : 'Expense'} '
        '${SpendWiseFormatters.formatMyr(saved.amount)} saved.',
      );
      widget.onSaved?.call();
    } catch (e) {
      if (mounted) {
        _showSnack('Could not save transaction: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Uint8List? _tryDecodeThumb() {
    final raw = _receiptThumbBase64?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FinanceViewModel>();
    final categories = vm.categories;
    final activeCategoryId = _resolveDefaultCategoryId(categories);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIncome = _type == TransactionType.income;
    final accentColor = isIncome
        ? SpendWiseStatus.onTrack.color(context)
        : scheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'Quick Add'),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Pill Expense / Income toggle
                    _TypePillSwitch(
                      selected: _type,
                      onChanged: (next) {
                        if (next == _type) return;
                        HapticFeedback.selectionClick();
                        setState(() {
                          _type = next;
                          if (!_isEditing) {
                            _selectedCategoryId = null;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // 2. Centered large MYR amount hero card + quick chips
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: Column(
                        children: [
                          Text(
                            isIncome ? 'Income Amount' : 'Expense Amount',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'RM',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 220,
                                  ),
                                  child: TextFormField(
                                    controller: _amountController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    textAlign: TextAlign.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d{0,2}'),
                                      ),
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    style: SpendWiseTheme.tabular(
                                      TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1.0,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '0.00',
                                      hintStyle: SpendWiseTheme.tabular(
                                        TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurfaceVariant
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      errorBorder: InputBorder.none,
                                      focusedErrorBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    validator: (raw) {
                                      final text = (raw ?? '').trim();
                                      if (text.isEmpty) {
                                        return 'Enter an amount in RM.';
                                      }
                                      final parsed = double.tryParse(text);
                                      if (parsed == null || parsed <= 0) {
                                        return 'Amount must be greater than RM 0.';
                                      }
                                      if (parsed > 999999.99) {
                                        return 'Amount is unrealistically large.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final chipVal in _quickAmounts)
                                ActionChip(
                                  label: Text('+RM $chipVal'),
                                  onPressed: () => _addQuickAmount(chipVal),
                                ),
                              if (_amountController.text.trim().isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.backspace_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Clear'),
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _amountController.clear();
                                    setState(() {});
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 3. 4-Column colored circular category grid
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Category',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ManageCategoriesScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.tune_rounded, size: 18),
                          label: const Text('Manage'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: categories.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: Text('Loading categories...'),
                              ),
                            )
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: categories.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 8,
                                mainAxisExtent:
                                    MediaQuery.textScalerOf(context).scale(12) *
                                            1.6 +
                                        76,
                              ),
                              itemBuilder: (context, index) {
                                final cat = categories[index];
                                final isSelected = cat.id == activeCategoryId;
                                return _CategoryGridTile(
                                  category: cat,
                                  isSelected: isSelected,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _selectedCategoryId = cat.id;
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 16),

                    // 4. Compact Date & Note Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _pickDate,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: SpendWiseTheme.minTouchTarget,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        Icons.calendar_month_rounded,
                                        color: scheme.onPrimaryContainer,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Date',
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            SpendWiseFormatters.formatShortDate(
                                              _selectedDate,
                                            ),
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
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
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: const Text('Today'),
                                selected: DateUtils.isSameDay(
                                  _selectedDate,
                                  DateTime.now(),
                                ),
                                onSelected: (_) {
                                  final now = DateTime.now();
                                  setState(() {
                                    _selectedDate = DateTime(
                                      now.year,
                                      now.month,
                                      now.day,
                                      now.hour,
                                      now.minute,
                                    );
                                  });
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Yesterday'),
                                selected: DateUtils.isSameDay(
                                  _selectedDate,
                                  DateTime.now().subtract(
                                    const Duration(days: 1),
                                  ),
                                ),
                                onSelected: (_) {
                                  final y = DateTime.now().subtract(
                                    const Duration(days: 1),
                                  );
                                  setState(() {
                                    _selectedDate = DateTime(
                                      y.year,
                                      y.month,
                                      y.day,
                                      12,
                                      0,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(),
                          ),
                          TextFormField(
                            controller: _noteController,
                            maxLength: 120,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Note (optional)',
                              hintText:
                                  'e.g. Nasi lemak, MRT reload, lab printing',
                              prefixIcon: Icon(Icons.edit_note_rounded),
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 5. Receipt Photo Slot Card
                    _ReceiptSlotCard(
                      receiptFile: _receiptFile,
                      thumbBytes: _tryDecodeThumb(),
                      fileSizeBytes: _receiptSizeBytes,
                      isBusy: _isPickingReceipt,
                      onCamera: () => _handleReceiptPick(fromCamera: true),
                      onGallery: () => _handleReceiptPick(fromCamera: false),
                      onPreview: () {
                        if (widget.onPreviewReceipt != null) {
                          widget.onPreviewReceipt!(
                            _receiptFile,
                            _receiptThumbBase64,
                          );
                        } else {
                          _showSnack(
                            'Receipt attached: ${_receiptFile ?? 'Thumbnail ready'}',
                          );
                        }
                      },
                      onRemove: () {
                        HapticFeedback.selectionClick();
                        final removed = _receiptFile;
                        if (removed != null &&
                            _capturedSessionFiles.contains(removed) &&
                            removed != _originalReceiptFile) {
                          _capturedSessionFiles.remove(removed);
                          widget.onDeleteOrphanReceipt?.call(removed);
                        }
                        setState(() {
                          _receiptFile = null;
                          _receiptThumbBase64 = null;
                          _receiptSizeBytes = null;
                        });
                      },
                    ),
                    const SizedBox(height: 22),

                    // 6. Save Action Button
                    FilledButton.icon(
                      onPressed: _isSaving ? null : () => _handleSave(vm),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                              ),
                            )
                          : Icon(
                              _isEditing
                                  ? Icons.check_circle_rounded
                                  : Icons.save_rounded,
                            ),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : _isEditing
                                ? 'Update Transaction'
                                : isIncome
                                    ? 'Save Income'
                                    : 'Save Expense',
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
}

class _TypePillSwitch extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  const _TypePillSwitch({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget segment(TransactionType type, IconData icon, Color activeColor) {
      final active = selected == type;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: InkWell(
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            onTap: () => onChanged(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(
                minHeight: SpendWiseTheme.minTouchTarget,
              ),
              decoration: BoxDecoration(
                color: active ? activeColor : Colors.transparent,
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: active ? Colors.white : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    type.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? SpendWiseTheme.darkCard : const Color(0xFFE7EEEC),
        borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
      ),
      child: Row(
        children: [
          segment(
            TransactionType.expense,
            Icons.arrow_upward_rounded,
            SpendWiseStatus.overBudget.color(context),
          ),
          segment(
            TransactionType.income,
            Icons.arrow_downward_rounded,
            SpendWiseStatus.onTrack.color(context),
          ),
        ],
      ),
    );
  }
}

class _CategoryGridTile extends StatelessWidget {
  final CategoryItem category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryGridTile({
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${category.name} category',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? category.color.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? category.color : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? category.color
                      : category.color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  category.icon,
                  size: 22,
                  color: isSelected ? Colors.white : category.color,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? category.color : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptSlotCard extends StatelessWidget {
  final String? receiptFile;
  final Uint8List? thumbBytes;
  final int? fileSizeBytes;
  final bool isBusy;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onPreview;
  final VoidCallback onRemove;

  const _ReceiptSlotCard({
    required this.receiptFile,
    required this.thumbBytes,
    required this.fileSizeBytes,
    required this.isBusy,
    required this.onCamera,
    required this.onGallery,
    required this.onPreview,
    required this.onRemove,
  });

  bool get _hasReceipt =>
      (receiptFile != null && receiptFile!.trim().isNotEmpty) ||
      thumbBytes != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.elevatedCard(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 20,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Receipt Photo (Optional)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_hasReceipt) ...[
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onPreview,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: scheme.primaryContainer,
                      child: thumbBytes != null
                          ? Image.memory(
                              thumbBytes!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.receipt_rounded,
                                color: scheme.onPrimaryContainer,
                              ),
                            )
                          : Icon(
                              Icons.receipt_rounded,
                              color: scheme.onPrimaryContainer,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        receiptFile ?? 'Receipt attached',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fileSizeBytes != null
                            ? '${SpendWiseFormatters.formatFileSize(fileSizeBytes!)} · Stored privately'
                            : 'Tap preview to inspect full receipt',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Preview receipt',
                  onPressed: onPreview,
                  icon: const Icon(Icons.zoom_in_rounded),
                ),
                IconButton(
                  tooltip: 'Remove receipt',
                  color: scheme.error,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ] else ...[
            Text(
              'Attach a compressed receipt photo for self-checks or club claims. '
              'Stored privately on your device.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onCamera,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.photo_camera_rounded, size: 18),
                    label: const Text(
                      'Camera',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: isBusy ? null : onGallery,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: const Text(
                      'Gallery',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
