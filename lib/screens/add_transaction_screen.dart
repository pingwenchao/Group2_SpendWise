import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/transaction_item.dart';
import '../services/ai_advisor_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/ios_components.dart';
import 'manage_categories_screen.dart';

/// Lightweight receipt payload returned by optional camera/gallery callbacks,
/// keeping [AddTransactionScreen] decoupled from unmerged peer branches.
class ReceiptAttachmentData {
  final String? fileName;
  final String? thumbBase64;
  final int? fileSizeBytes;
  final Uint8List? bytes;
  final String? message;
  final bool isError;

  const ReceiptAttachmentData({
    this.fileName,
    this.thumbBase64,
    this.fileSizeBytes,
    this.bytes,
    this.message,
    this.isError = false,
  });

  bool get hasAttachment =>
      (fileName != null && fileName!.trim().isNotEmpty) ||
      (thumbBase64 != null && thumbBase64!.trim().isNotEmpty);
}

/// Fast multi-currency transaction entry & edit screen featuring:
/// - Pill `Expense / Income` toggle
/// - Large centered tabular amount input + interactive currency picker + FX conversion
/// - Dynamic quick amount chips matching the selected entry currency
/// - 4-column colored circular category grid + Manage link
/// - Date picker, Today/Yesterday chips, optional note, and receipt slot
class AddTransactionScreen extends StatefulWidget {
  final TransactionItem? initialTransaction;
  final bool autoTriggerCamera;
  final Future<ReceiptAttachmentData?> Function()? onCaptureReceipt;
  final Future<ReceiptAttachmentData?> Function()? onPickGallery;
  final void Function(String? receiptFile, String? thumbBase64)?
      onPreviewReceipt;
  final Future<void> Function(String fileName)? onDeleteOrphanReceipt;
  final Future<void> Function(TransactionItem saved)? onAfterSaveBudgetCheck;
  final Future<ReceiptScanResult?> Function(
    String? receiptFile,
    String? thumbBase64,
    Uint8List? rawBytes,
    List<CategoryItem> categories,
  )? onScanReceipt;
  final Future<QuickExpenseParseResult?> Function(
    String text,
    List<CategoryItem> categories,
  )? onParseQuickText;
  final bool initialAiMode;
  final String? initialAiPrompt;
  final bool autoAiScanOnReceipt;
  final String? aiScanQuotaLabel;
  final double? prefillAmount;
  final String? prefillNote;
  final String? prefillCategoryName;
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
    this.onScanReceipt,
    this.onParseQuickText,
    this.initialAiMode = false,
    this.initialAiPrompt,
    this.autoAiScanOnReceipt = false,
    this.aiScanQuotaLabel,
    this.prefillAmount,
    this.prefillNote,
    this.prefillCategoryName,
    this.onSaved,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  String? _selectedCategoryId;
  late DateTime _selectedDate;
  String? _receiptFile;
  String? _receiptThumbBase64;
  Uint8List? _receiptBytes;
  int? _receiptSizeBytes;
  late final String? _originalReceiptFile;
  final List<String> _capturedSessionFiles = [];
  bool _didSave = false;
  bool _isSaving = false;
  bool _isPickingReceipt = false;
  bool _isScanningReceipt = false;
  bool _isAiMode = false;
  bool _isParsingText = false;
  late final TextEditingController _aiPromptController;
  QuickExpenseParseResult? _pendingAiResult;
  String? _aiParseError;

  String? _entryCurrencyCode;
  double? _customFxRate;

  bool get _isEditing => widget.initialTransaction != null;
  bool get _supportsAiMode => !_isEditing && widget.onParseQuickText != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    _isAiMode = _supportsAiMode && widget.initialAiMode;
    _aiPromptController = TextEditingController(
      text: widget.initialAiPrompt?.trim() ?? '',
    );
    _type = tx?.type ?? TransactionType.expense;
    _selectedCategoryId = tx?.categoryId;
    _selectedDate = tx?.date ?? DateTime.now();
    _receiptFile = tx?.receiptFile;
    _originalReceiptFile = tx?.receiptFile;
    _receiptThumbBase64 = tx?.receiptThumbBase64;

    if (tx != null && tx.hasOriginalCurrency) {
      _entryCurrencyCode = CurrencyCatalog.normalizeCode(tx.originalCurrency);
      final origCfg = CurrencyCatalog.byCode(_entryCurrencyCode);
      _amountController = TextEditingController(
        text: tx.originalAmount!.toStringAsFixed(origCfg.decimals),
      );
      if (tx.originalAmount! > 0) {
        _customFxRate = tx.amount / tx.originalAmount!;
      }
    } else {
      final baseDecimals =
          CurrencyCatalog.byCode(SpendWiseFormatters.activeCurrencyCode).decimals;
      final prefill = widget.prefillAmount;
      _amountController = TextEditingController(
        text: tx != null
            ? tx.amount.toStringAsFixed(baseDecimals)
            : (prefill != null && prefill > 0
                ? prefill.toStringAsFixed(baseDecimals)
                : ''),
      );
    }

    _noteController = TextEditingController(
      text: tx?.note ?? widget.prefillNote ?? '',
    );

    if (widget.initialAiPrompt != null &&
        widget.initialAiPrompt!.trim().isNotEmpty &&
        _supportsAiMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _runQuickParse();
      });
    } else if (widget.autoTriggerCamera && widget.onCaptureReceipt != null) {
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
    _aiPromptController.dispose();
    super.dispose();
  }

  String _activeBaseCurrency(BuildContext context) {
    try {
      return context.read<SettingsViewModel>().currencyCode;
    } catch (_) {
      return SpendWiseFormatters.activeCurrencyCode;
    }
  }

  String _effectiveEntryCurrency(String baseCode) =>
      CurrencyCatalog.normalizeCode(_entryCurrencyCode ?? baseCode);

  String? _resolveDefaultCategoryId(List<CategoryItem> categories) {
    if (categories.isEmpty) return null;
    if (_selectedCategoryId != null &&
        categories.any((c) => c.id == _selectedCategoryId)) {
      return _selectedCategoryId;
    }
    final preferredName = (widget.initialTransaction == null &&
            widget.prefillCategoryName != null &&
            widget.prefillCategoryName!.trim().isNotEmpty)
        ? widget.prefillCategoryName!.trim().toLowerCase()
        : (_type == TransactionType.income ? 'allowance' : 'food');
    for (final cat in categories) {
      if (cat.name.toLowerCase() == preferredName) return cat.id;
    }
    return categories.first.id;
  }

  void _addQuickAmount(int delta, CurrencyConfig entryCfg) {
    HapticFeedback.selectionClick();
    final current = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final next = (current + delta).clamp(0.0, FinanceViewModel.maxTransactionAmount);
    _amountController.text = entryCfg.decimals == 0
        ? next.round().toString()
        : (next == next.truncateToDouble()
            ? next.toInt().toString()
            : next.toStringAsFixed(entryCfg.decimals));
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

  Future<void> _openCurrencyPicker(
    BuildContext context,
    SettingsViewModel? settingsVm,
    String baseCode,
  ) async {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final currentEntry = _effectiveEntryCurrency(baseCode);

    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final scheme = theme.colorScheme;
        return SafeArea(
          top: false,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text(
                  l10n.addSelectCurrency,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              for (final cfg in CurrencyCatalog.supported)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: cfg.code == currentEntry
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    child: Text(
                      cfg.symbol,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: cfg.code == currentEntry
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${cfg.code} · ${cfg.localizedName(lang)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (cfg.code == baseCode) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.addBaseCurrencyBadge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: cfg.code == baseCode || settingsVm == null
                      ? null
                      : Text(
                          l10n.addFxRateInfo(
                            cfg.code,
                            _formatRate(
                              settingsVm.exchangeRateService
                                  .rateBetween(cfg.code, baseCode),
                            ),
                            baseCode,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                  trailing: cfg.code == currentEntry
                      ? Icon(Icons.check_rounded, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(cfg.code),
                ),
            ],
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    if (picked != currentEntry) {
      HapticFeedback.selectionClick();
      setState(() {
        _entryCurrencyCode = picked;
        _customFxRate = null;
      });
    }
  }

  Future<void> _openCustomRateDialog(
    BuildContext context, {
    required String fromCode,
    required String toCode,
    required double currentRate,
  }) async {
    final l10n = context.l10n;
    final controller = TextEditingController(
      text: _formatRate(_customFxRate ?? currentRate),
    );
    final formKey = GlobalKey<FormState>();

    final action = await showDialog<({bool reset, double? rate})>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(l10n.addFxCustomRateTitle),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,6}')),
            ],
            decoration: InputDecoration(
              labelText: l10n.addFxCustomRateLabel(fromCode, toCode),
              helperText: l10n.addFxCustomRateHint,
            ),
            validator: (raw) {
              final text = (raw ?? '').trim();
              if (text.isEmpty) return null;
              final parsed = double.tryParse(text);
              if (parsed == null || !parsed.isFinite || parsed <= 0) {
                return l10n.addFxRateInvalid;
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop((reset: true, rate: null)),
            child: Text(l10n.addFxResetRate),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              final text = controller.text.trim();
              Navigator.of(dialogContext).pop((
                reset: text.isEmpty,
                rate: text.isEmpty ? null : double.parse(text),
              ));
            },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );

    controller.dispose();
    if (action == null || !mounted) return;
    setState(() {
      _customFxRate = action.reset ? null : action.rate;
    });
  }

  String _formatRate(double rate) {
    if (rate >= 10) return rate.toStringAsFixed(2);
    if (rate >= 1) return rate.toStringAsFixed(3);
    return rate.toStringAsFixed(4);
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
          _receiptBytes = result.bytes;
          _receiptSizeBytes = result.fileSizeBytes;
        });
        HapticFeedback.lightImpact();
        if (result.message != null && result.message!.isNotEmpty) {
          _showSnack(result.message!);
        }
        if ((widget.autoAiScanOnReceipt || _isAiMode) &&
            widget.onScanReceipt != null &&
            !_isScanningReceipt) {
          final vm = context.read<FinanceViewModel>();
          final baseCode = _activeBaseCurrency(context);
          await _handleScanReceipt(
            vm.categories,
            baseCode,
            buildInlineCard: _isAiMode,
          );
        }
      } else if (result.message != null && result.message!.isNotEmpty) {
        _showSnack(result.message!);
      }
    } catch (e) {
      if (mounted) {
        _showSnack(context.l10n.receiptAttachFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingReceipt = false);
      }
    }
  }

  Future<void> _handleSave(
    FinanceViewModel vm,
    SettingsViewModel? settingsVm, {
    bool skipFormValidation = false,
  }) async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!skipFormValidation && _formKey.currentState?.validate() != true) return;

    final l10n = context.l10n;
    final rawAmount = double.tryParse(_amountController.text.trim());
    if (rawAmount == null || !rawAmount.isFinite || rawAmount <= 0) {
      _showSnack(l10n.addAmountHintPositive);
      return;
    }

    final baseCode = settingsVm?.currencyCode ?? _activeBaseCurrency(context);
    final entryCode = _effectiveEntryCurrency(baseCode);
    final isForeign = entryCode != baseCode;

    final double baseAmount;
    if (isForeign) {
      if (settingsVm != null) {
        baseAmount = settingsVm.exchangeRateService.convert(
          rawAmount,
          from: entryCode,
          to: baseCode,
          customRate: _customFxRate,
        );
      } else {
        final rate = _customFxRate ??
            (CurrencyCatalog.byCode(baseCode).fallbackRateFromMyr /
                CurrencyCatalog.byCode(entryCode).fallbackRateFromMyr);
        baseAmount = ((rawAmount * rate) * 100).round() / 100.0;
      }
    } else {
      baseAmount = rawAmount;
    }

    final categoryId = _resolveDefaultCategoryId(vm.categories);
    if (categoryId == null) {
      _showSnack(l10n.addLoadingCategories);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final saved = await vm.saveTransaction(
        id: widget.initialTransaction?.id,
        type: _type,
        amount: baseAmount,
        categoryId: categoryId,
        date: _selectedDate,
        note: _noteController.text.trim(),
        receiptFile: _receiptFile,
        receiptThumbBase64: _receiptThumbBase64,
        originalAmount: isForeign ? rawAmount : null,
        originalCurrency: isForeign ? entryCode : null,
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
        _receiptBytes = null;
        _receiptSizeBytes = null;
        _entryCurrencyCode = null;
        _customFxRate = null;
        _selectedDate = DateTime.now();
      });

      _showSnack(
        l10n.addSavedMsg(
          _type.localizedLabel(l10n),
          SpendWiseFormatters.formatMoney(saved.amount, currencyCode: baseCode),
        ),
      );
      widget.onSaved?.call();
    } catch (e) {
      if (mounted) {
        _showSnack('${l10n.commonGenericError} ($e)');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _handleScanReceipt(
    List<CategoryItem> categories,
    String baseCode, {
    bool buildInlineCard = false,
  }) async {
    final scanner = widget.onScanReceipt;
    if (scanner == null || _isScanningReceipt) return;
    final l10n = context.l10n;

    setState(() {
      _isScanningReceipt = true;
      if (buildInlineCard) _aiParseError = null;
    });
    ReceiptScanResult? scanned;
    try {
      scanned = await scanner(
        _receiptFile,
        _receiptThumbBase64,
        _receiptBytes,
        categories,
      );
    } catch (e) {
      if (mounted) {
        _showSnack(l10n.aiScanFailed('$e'));
      }
      return;
    } finally {
      if (mounted) {
        setState(() => _isScanningReceipt = false);
      }
    }

    if (!mounted || scanned == null) return;
    if (!scanned.isSuccess) {
      final errText = scanned.errorMessage == AiAdvisorService.noApiKeyCode
          ? l10n.aiScanNoKey
          : l10n.aiScanFailed(scanned.errorMessage ?? 'UNKNOWN');
      if (buildInlineCard) {
        setState(() => _aiParseError = errText);
      } else {
        _showSnack(errText);
      }
      return;
    }

    final result = scanned;
    if (buildInlineCard && result.amount != null && result.amount! > 0) {
      setState(() {
        _pendingAiResult = QuickExpenseParseResult(
          type: TransactionType.expense,
          amount: result.amount,
          currencyCode: result.currencyCode ?? baseCode,
          categoryHint: result.suggestedCategoryName,
          date: result.date ?? DateTime.now(),
          note: result.merchantNote,
          usedCloudAi: true,
        );
        _aiParseError = null;
      });
      return;
    }

    final localeCode = Localizations.localeOf(context).languageCode;
    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dL10n = dialogContext.l10n;
        final lines = <Widget>[
          Text(dL10n.aiScanConfirmBody),
          const SizedBox(height: 12),
          if (result.amount != null)
            Text(
              '${dL10n.aiScanFieldAmount}: ${result.amount!.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          if (result.currencyCode != null)
            Text('${dL10n.aiScanFieldCurrency}: ${result.currencyCode}'),
          if (result.date != null)
            Text(
              '${dL10n.aiScanFieldDate}: ${SpendWiseFormatters.formatShortDate(result.date!, localeCode: localeCode)}',
            ),
          if (result.merchantNote != null && result.merchantNote!.isNotEmpty)
            Text('${dL10n.aiScanFieldNote}: ${result.merchantNote}'),
          if (result.suggestedCategoryName != null)
            Text('${dL10n.aiScanFieldCategory}: ${result.suggestedCategoryName}'),
        ];
        return AlertDialog(
          scrollable: true,
          title: Text(dL10n.aiScanConfirmTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: lines,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dL10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dL10n.aiScanApply),
            ),
          ],
        );
      },
    );

    if (apply != true || !mounted) return;
    setState(() {
      if (result.currencyCode != null &&
          CurrencyCatalog.supported
              .any((c) => c.code == result.currencyCode)) {
        _entryCurrencyCode = result.currencyCode == baseCode
            ? null
            : result.currencyCode;
        _customFxRate = null;
      }
      if (result.amount != null && result.amount! > 0) {
        final cfg = CurrencyCatalog.byCode(_effectiveEntryCurrency(baseCode));
        _amountController.text = result.amount!.toStringAsFixed(cfg.decimals);
      }
      if (result.date != null) {
        _selectedDate = result.date!;
      }
      if (result.merchantNote != null && result.merchantNote!.isNotEmpty) {
        _noteController.text = result.merchantNote!;
      }
      if (result.suggestedCategoryName != null) {
        final target = result.suggestedCategoryName!.trim().toLowerCase();
        for (final cat in categories) {
          if (cat.name.trim().toLowerCase() == target ||
              cat.localizedName(l10n).trim().toLowerCase() == target) {
            _selectedCategoryId = cat.id;
            break;
          }
        }
      }
    });
    _showSnack(l10n.aiScanApplied);
  }

  Future<void> _runQuickParse() async {
    final parser = widget.onParseQuickText;
    if (parser == null || _isParsingText) return;
    final text = _aiPromptController.text.trim();
    final l10n = context.l10n;
    if (text.isEmpty) {
      setState(() => _aiParseError = l10n.addAiEmptyPrompt);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isParsingText = true;
      _aiParseError = null;
    });
    try {
      final vm = context.read<FinanceViewModel>();
      final parsed = await parser(text, vm.categories);
      if (!mounted) return;
      if (parsed == null || !parsed.isSuccess) {
        setState(() {
          _pendingAiResult = null;
          _aiParseError = l10n.addAiNoAmountFound;
        });
        return;
      }
      HapticFeedback.lightImpact();
      setState(() {
        _pendingAiResult = parsed;
        _aiParseError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _aiParseError = l10n.addAiNoAmountFound);
      }
    } finally {
      if (mounted) {
        setState(() => _isParsingText = false);
      }
    }
  }

  String? _matchCategoryIdByHint(
    String? hint,
    List<CategoryItem> categories,
    dynamic l10n,
  ) {
    if (hint == null || hint.trim().isEmpty || categories.isEmpty) return null;
    final target = hint.trim().toLowerCase();
    for (final cat in categories) {
      if (cat.name.trim().toLowerCase() == target ||
          cat.localizedName(l10n).trim().toLowerCase() == target) {
        return cat.id;
      }
    }
    for (final cat in categories) {
      if (cat.name.trim().toLowerCase().contains(target) ||
          target.contains(cat.name.trim().toLowerCase())) {
        return cat.id;
      }
    }
    return null;
  }

  void _applyParsedResultToForm(
    QuickExpenseParseResult parsed,
    List<CategoryItem> categories,
    String baseCode,
  ) {
    final l10n = context.l10n;
    _type = parsed.type;
    if (parsed.currencyCode != null &&
        CurrencyCatalog.supported.any((c) => c.code == parsed.currencyCode)) {
      _entryCurrencyCode =
          parsed.currencyCode == baseCode ? null : parsed.currencyCode;
      _customFxRate = null;
    } else {
      _entryCurrencyCode = null;
      _customFxRate = null;
    }
    if (parsed.amount != null && parsed.amount! > 0) {
      final cfg = CurrencyCatalog.byCode(_effectiveEntryCurrency(baseCode));
      _amountController.text = parsed.amount!.toStringAsFixed(cfg.decimals);
    }
    if (parsed.date != null) {
      _selectedDate = parsed.date!;
    }
    _noteController.text = parsed.note ?? '';
    final matchedCat =
        _matchCategoryIdByHint(parsed.categoryHint, categories, l10n);
    _selectedCategoryId = matchedCat;
  }

  Future<void> _confirmAndSaveAiResult(
    FinanceViewModel vm,
    SettingsViewModel? settingsVm,
    String baseCode,
  ) async {
    final parsed = _pendingAiResult;
    if (parsed == null || !parsed.isSuccess || _isSaving) return;
    _applyParsedResultToForm(parsed, vm.categories, baseCode);
    setState(() => _pendingAiResult = null);
    _aiPromptController.clear();
    await _handleSave(vm, settingsVm, skipFormValidation: true);
  }

  Widget _buildAiQuickLogBody(
    BuildContext context,
    FinanceViewModel vm,
    SettingsViewModel? settingsVm,
    String baseCode,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final samples = [l10n.addAiSample1, l10n.addAiSample2, l10n.addAiSample3];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Natural language quick-log card (pure white + integrated Apple input bar)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: SpendWiseTheme.elevatedCard(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: SpendWiseTheme.mintSoft(context),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: scheme.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.addAiInputTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          l10n.addAiInputSubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
              Container(
                padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                decoration: BoxDecoration(
                  color: SpendWiseTheme.tonalFill(context),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _aiPromptController,
                        enabled: !_isParsingText,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _runQuickParse(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.addAiInputHint,
                          hintStyle: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13.5,
                            color: scheme.onSurfaceVariant,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    MintGradientButton(
                      height: 40,
                      minWidth: 68,
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      onPressed: _isParsingText ? null : _runQuickParse,
                      child: _isParsingText
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              l10n.addAiParseBtn,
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
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sample in samples)
                    Material(
                      color: SpendWiseTheme.tonalFill(context),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _isParsingText
                            ? null
                            : () {
                                _aiPromptController.text = sample;
                                _runQuickParse();
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Text(
                            sample,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (_aiParseError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _aiParseError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Unified AI Parsed Confirmation Card
        if (_pendingAiResult != null && _pendingAiResult!.isSuccess) ...[
          _buildAiConfirmCard(
            context,
            _pendingAiResult!,
            vm,
            settingsVm,
            baseCode,
          ),
          const SizedBox(height: 14),
        ],

        // 3. 1-Tap AI Receipt Auto-Scan Card (matched icon badge & tonal secondary)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: SpendWiseTheme.elevatedCard(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: SpendWiseTheme.mintSoft(context),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.document_scanner_rounded,
                      color: scheme.primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.addAiReceiptTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.aiScanQuotaLabel != null &&
                      widget.aiScanQuotaLabel!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: SpendWiseTheme.mintSoft(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.aiScanQuotaLabel!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.addAiReceiptSubtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              if (_isScanningReceipt || _isPickingReceipt)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          _isScanningReceipt
                              ? l10n.aiScanning
                              : l10n.addReceiptProcessing,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: MintGradientButton(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onPressed: () => _handleReceiptPick(fromCamera: true),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.photo_camera_rounded, size: 18),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n.addAiSnapAutoLog,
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
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: SpendWiseTheme.tonalFill(context),
                          foregroundColor: scheme.onSurface,
                          minimumSize: const Size(48, 46),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SpendWiseTheme.controlRadius,
                            ),
                          ),
                        ),
                        onPressed: () => _handleReceiptPick(fromCamera: false),
                        icon: const Icon(
                          Icons.photo_library_rounded,
                          size: 18,
                        ),
                        label: Text(
                          l10n.addReceiptGallery,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAiConfirmCard(
    BuildContext context,
    QuickExpenseParseResult parsed,
    FinanceViewModel vm,
    SettingsViewModel? settingsVm,
    String baseCode,
  ) {
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final entryCode =
        CurrencyCatalog.normalizeCode(parsed.currencyCode ?? baseCode);
    final amountVal = parsed.amount ?? 0.0;
    final isForeign = entryCode != baseCode;
    final convertedBase = isForeign
        ? (settingsVm != null
            ? settingsVm.exchangeRateService.convert(
                amountVal,
                from: entryCode,
                to: baseCode,
              )
            : amountVal *
                (CurrencyCatalog.byCode(baseCode).fallbackRateFromMyr /
                    CurrencyCatalog.byCode(entryCode).fallbackRateFromMyr))
        : amountVal;
    final matchedCatId =
        _matchCategoryIdByHint(parsed.categoryHint, vm.categories, l10n);
    CategoryItem? matchedCat;
    for (final c in vm.categories) {
      if (c.id == matchedCatId) {
        matchedCat = c;
        break;
      }
    }
    matchedCat ??= vm.categories.isNotEmpty ? vm.categories.first : null;
    final isIncome = parsed.type == TransactionType.income;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: SpendWiseTheme.aiStageCardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SpendWiseTheme.mintSoft(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  parsed.usedCloudAi ? l10n.aiBadgeGemini : l10n.aiBadgeOffline,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SpendWiseTheme.tonalFill(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  parsed.type.localizedLabel(l10n),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.commonClear,
                onPressed: () => setState(() => _pendingAiResult = null),
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            SpendWiseFormatters.formatMoney(
              amountVal,
              currencyCode: entryCode,
            ),
            style: SpendWiseTheme.tabular(
              theme.textTheme.headlineSmall!.copyWith(
                fontWeight: FontWeight.w800,
                color: isIncome
                    ? SpendWiseStatus.onTrack.color(context)
                    : scheme.onSurface,
              ),
            ),
          ),
          if (isForeign)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '≈ ${SpendWiseFormatters.formatMoney(convertedBase, currencyCode: baseCode)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (matchedCat != null)
                _InlineMetaPill(
                  icon: matchedCat.icon,
                  iconColor: matchedCat.color,
                  label: matchedCat.localizedName(l10n),
                ),
              _InlineMetaPill(
                icon: Icons.calendar_today_rounded,
                iconColor: scheme.onSurfaceVariant,
                label: SpendWiseFormatters.formatShortDate(
                  parsed.date ?? DateTime.now(),
                  localeCode: localeCode,
                ),
              ),
              if (_receiptFile != null || _receiptThumbBase64 != null)
                _InlineMetaPill(
                  icon: Icons.receipt_long_rounded,
                  iconColor: scheme.primary,
                  label: l10n.addReceiptAttached,
                ),
            ],
          ),
          if (parsed.note != null && parsed.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              parsed.note!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: SpendWiseTheme.tonalFill(context),
                    foregroundColor: scheme.onSurface,
                    minimumSize: const Size(48, 46),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        SpendWiseTheme.controlRadius,
                      ),
                    ),
                  ),
                  onPressed: _isSaving
                      ? null
                      : () {
                          setState(() {
                            _applyParsedResultToForm(
                              parsed,
                              vm.categories,
                              baseCode,
                            );
                            _isAiMode = false;
                          });
                        },
                  child: Text(
                    l10n.addAiTweakBtn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: MintGradientButton(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  onPressed: _isSaving
                      ? null
                      : () => _confirmAndSaveAiResult(
                            vm,
                            settingsVm,
                            baseCode,
                          ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.check_rounded, size: 18),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.addAiConfirmSaveBtn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
    final l10n = context.l10n;
    final localeCode = Localizations.localeOf(context).languageCode;
    final vm = context.watch<FinanceViewModel>();
    SettingsViewModel? settingsVm;
    try {
      settingsVm = context.watch<SettingsViewModel>();
    } catch (_) {
      settingsVm = null;
    }

    final baseCode = settingsVm?.currencyCode ?? _activeBaseCurrency(context);
    final entryCode = _effectiveEntryCurrency(baseCode);
    final entryCfg = CurrencyCatalog.byCode(entryCode);
    final isForeign = entryCode != baseCode;

    final autoRate = settingsVm != null
        ? settingsVm.exchangeRateService.rateBetween(entryCode, baseCode)
        : (CurrencyCatalog.byCode(baseCode).fallbackRateFromMyr /
            entryCfg.fallbackRateFromMyr);
    final effectiveRate = _customFxRate ?? autoRate;
    final typedAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final convertedPreview = isForeign && typedAmount > 0
        ? (settingsVm != null
            ? settingsVm.exchangeRateService.convert(
                typedAmount,
                from: entryCode,
                to: baseCode,
                customRate: _customFxRate,
              )
            : typedAmount * effectiveRate)
        : 0.0;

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
        title: Text(_isEditing ? l10n.addEditTitle : l10n.addTitle),
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              SpendWiseTheme.pageHorizontalPadding,
              8,
              SpendWiseTheme.pageHorizontalPadding,
              32,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_supportsAiMode) ...[
                      AppleSegmentedControl<bool>(
                        value: _isAiMode,
                        onChanged: (next) {
                          if (next == _isAiMode) return;
                          HapticFeedback.selectionClick();
                          setState(() => _isAiMode = next);
                        },
                        segments: [
                          (value: true, label: l10n.addModeAiQuick),
                          (value: false, label: l10n.addModeManual),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_isAiMode)
                      _buildAiQuickLogBody(context, vm, settingsVm, baseCode)
                    else ...[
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

                    // 2. Centered large multi-currency amount hero card + mint glow
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                      decoration: SpendWiseTheme.amountStageDecoration(context),
                      child: Column(
                        children: [
                          Text(
                            isIncome
                                ? l10n.addIncomeAmount
                                : l10n.addExpenseAmount,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Semantics(
                                button: true,
                                label: l10n.addSelectCurrency,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => _openCurrencyPicker(
                                    context,
                                    settingsVm,
                                    baseCode,
                                  ),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: SpendWiseTheme.minTouchTarget,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          accentColor.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          entryCfg.symbol,
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: accentColor,
                                          ),
                                        ),
                                        Icon(
                                          Icons.arrow_drop_down_rounded,
                                          color: accentColor,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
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
                                        TextInputType.numberWithOptions(
                                      decimal: entryCfg.decimals > 0,
                                    ),
                                    textAlign: TextAlign.center,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        entryCfg.decimals == 0
                                            ? RegExp(r'^\d*')
                                            : RegExp(r'^\d*\.?\d{0,2}'),
                                      ),
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    style: SpendWiseTheme.tabular(
                                      TextStyle(
                                        fontSize: 42,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1.4,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          entryCfg.decimals == 0 ? '0' : '0.00',
                                      hintStyle: SpendWiseTheme.tabular(
                                        TextStyle(
                                          fontSize: 42,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.onSurfaceVariant
                                              .withValues(alpha: 0.30),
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
                                        return l10n.addAmountHintEmpty;
                                      }
                                      final parsed = double.tryParse(text);
                                      if (parsed == null || parsed <= 0) {
                                        return l10n.addAmountHintPositive;
                                      }
                                      if (parsed >
                                          FinanceViewModel.maxTransactionAmount) {
                                        return l10n.addAmountHintMax;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isForeign) ...[
                            const SizedBox(height: 12),
                            _FxConversionBanner(
                              fromCode: entryCode,
                              toCode: baseCode,
                              rateText: _formatRate(effectiveRate),
                              convertedText: typedAmount > 0
                                  ? SpendWiseFormatters.formatMoney(
                                      convertedPreview,
                                      currencyCode: baseCode,
                                    )
                                  : null,
                              rateSourceLabel: _customFxRate != null
                                  ? l10n.addFxManualLabel
                                  : (settingsVm?.hasLiveRates == true
                                      ? l10n.addFxLiveLabel
                                      : l10n.addFxReferenceLabel),
                              isRefreshing:
                                  settingsVm?.isRefreshingRates ?? false,
                              onEditRate: () => _openCustomRateDialog(
                                context,
                                fromCode: entryCode,
                                toCode: baseCode,
                                currentRate: autoRate,
                              ),
                              onRefresh: settingsVm == null
                                  ? null
                                  : () async {
                                      final ok = await settingsVm!
                                          .refreshExchangeRates();
                                      if (!mounted) return;
                                      setState(() => _customFxRate = null);
                                      _showSnack(
                                        ok
                                            ? l10n.addFxRatesUpdated
                                            : l10n.addFxRatesFallback,
                                      );
                                    },
                            ),
                          ],
                          const SizedBox(height: 14),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final chipVal in entryCfg.quickChips)
                                ActionChip(
                                  label: Text('+${entryCfg.prefix}$chipVal'),
                                  onPressed: () =>
                                      _addQuickAmount(chipVal, entryCfg),
                                ),
                              if (_amountController.text.trim().isNotEmpty)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.backspace_outlined,
                                    size: 16,
                                  ),
                                  label: Text(l10n.commonClear),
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
                            l10n.addCategoryLabel,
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
                          label: Text(l10n.commonManage),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: categories.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(16),
                              child: Center(
                                child: Text(l10n.addLoadingCategories),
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
                                            l10n.addDateLabel,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                          Text(
                                            SpendWiseFormatters.formatShortDate(
                                              _selectedDate,
                                              localeCode: localeCode,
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
                                label: Text(l10n.commonToday),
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
                                label: Text(l10n.commonYesterday),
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
                            decoration: InputDecoration(
                              labelText: l10n.addNoteLabel,
                              hintText: l10n.addNoteHint,
                              prefixIcon: const Icon(Icons.edit_note_rounded),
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
                      isScanning: _isScanningReceipt,
                      aiScanQuotaLabel: widget.aiScanQuotaLabel,
                      onScanWithAi: widget.onScanReceipt == null
                          ? null
                          : () => _handleScanReceipt(categories, baseCode),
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
                            '${l10n.addReceiptAttached}: ${_receiptFile ?? l10n.detailCloudThumb}',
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
                          _receiptBytes = null;
                          _receiptSizeBytes = null;
                        });
                      },
                    ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _isAiMode
          ? null
          : DecoratedBox(
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border(
            top: BorderSide(
              color: theme.brightness == Brightness.dark
                  ? SpendWiseTheme.darkOutline
                  : SpendWiseTheme.lightOutline,
              width: 0.5,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SpendWiseTheme.pageHorizontalPadding,
              10,
              SpendWiseTheme.pageHorizontalPadding,
              10,
            ),
            child: MintGradientButton(
              onPressed: _isSaving ? null : () => _handleSave(vm, settingsVm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isSaving) ...[
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else ...[
                    Icon(
                      _isEditing
                          ? Icons.check_circle_rounded
                          : Icons.check_rounded,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    _isSaving
                        ? l10n.commonSaving
                        : _isEditing
                            ? l10n.addUpdateTx
                            : isIncome
                                ? l10n.addSaveIncome
                                : l10n.addSaveExpense,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineMetaPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;

  const _InlineMetaPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SpendWiseTheme.tonalFill(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FxConversionBanner extends StatelessWidget {
  final String fromCode;
  final String toCode;
  final String rateText;
  final String? convertedText;
  final String rateSourceLabel;
  final bool isRefreshing;
  final VoidCallback onEditRate;
  final VoidCallback? onRefresh;

  const _FxConversionBanner({
    required this.fromCode,
    required this.toCode,
    required this.rateText,
    required this.convertedText,
    required this.rateSourceLabel,
    required this.isRefreshing,
    required this.onEditRate,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(
                Icons.currency_exchange_rounded,
                size: 16,
                color: scheme.primary,
              ),
              Text(
                '${l10n.addFxRateInfo(fromCode, rateText, toCode)} · $rateSourceLabel',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (convertedText != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.addFxConverted(convertedText!),
              style: SpendWiseTheme.tabular(
                theme.textTheme.titleSmall!.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            children: [
              TextButton.icon(
                onPressed: onEditRate,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.edit_rounded, size: 15),
                label: Text(l10n.addFxEditRate),
              ),
              if (onRefresh != null)
                TextButton.icon(
                  onPressed: isRefreshing ? null : onRefresh,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: isRefreshing
                      ? const SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded, size: 15),
                  label: Text(l10n.addFxRefresh),
                ),
            ],
          ),
        ],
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
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final thumbColor = isDark ? const Color(0xFF3A3A3C) : Colors.white;

    Widget segment(TransactionType type, IconData icon, Color activeColor) {
      final active = selected == type;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!active) {
                HapticFeedback.selectionClick();
                onChanged(type);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(
                minHeight: SpendWiseTheme.minTouchTarget - 4,
              ),
              decoration: BoxDecoration(
                color: active ? thumbColor : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow:
                    active && !isDark ? SpendWiseTheme.thumbShadow : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: active ? activeColor : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    type.localizedLabel(l10n),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: -0.1,
                      color:
                          active ? scheme.onSurface : scheme.onSurfaceVariant,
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
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SpendWiseTheme.tonalFill(context),
        borderRadius: BorderRadius.circular(13.5),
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
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final displayName = category.localizedName(l10n);

    return Semantics(
      button: true,
      selected: isSelected,
      label: displayName,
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
                displayName,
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
  final bool isScanning;
  final String? aiScanQuotaLabel;
  final VoidCallback? onScanWithAi;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onPreview;
  final VoidCallback onRemove;

  const _ReceiptSlotCard({
    required this.receiptFile,
    required this.thumbBytes,
    required this.fileSizeBytes,
    required this.isBusy,
    this.isScanning = false,
    this.aiScanQuotaLabel,
    this.onScanWithAi,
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
    final l10n = context.l10n;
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
                  l10n.addReceiptTitle,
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
                        receiptFile ?? l10n.addReceiptAttached,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fileSizeBytes != null
                            ? l10n.addReceiptStoredPrivately(
                                SpendWiseFormatters.formatFileSize(
                                  fileSizeBytes!,
                                ),
                              )
                            : l10n.addReceiptTapPreview,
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
                  tooltip: l10n.addReceiptPreviewTooltip,
                  onPressed: onPreview,
                  icon: const Icon(Icons.zoom_in_rounded),
                ),
                IconButton(
                  tooltip: l10n.addReceiptRemoveTooltip,
                  color: scheme.error,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            if (onScanWithAi != null) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: isScanning ? null : onScanWithAi,
                icon: isScanning
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(
                  isScanning
                      ? l10n.aiScanScanning
                      : (aiScanQuotaLabel != null &&
                              aiScanQuotaLabel!.isNotEmpty
                          ? '${l10n.aiScanBtn} ($aiScanQuotaLabel)'
                          : l10n.aiScanBtn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ] else ...[
            Text(
              l10n.addReceiptHint,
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
                    label: Text(
                      l10n.addReceiptCamera,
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
                    label: Text(
                      l10n.addReceiptGallery,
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
