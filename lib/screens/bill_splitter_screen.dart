import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/l10n_extensions.dart';
import '../models/group_models.dart';
import '../models/user_profile.dart';
import '../services/bill_splitter_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Callback invoked when publishing a calculated AA split to a linked circle.
typedef PublishSplitToGroupCallback = Future<void> Function({
  required SpendGroup group,
  required String title,
  required BillSplitCalculation calculation,
  required String currencyCode,
  required bool includeSc10,
  required bool includeSst6,
  required SplitMode mode,
});

/// 100% Free Malaysian Makan Bill Splitter supporting Service Charge 10%,
/// SST 6%, Equal/Custom split modes, Copy/Share, 1-tap Log My Share, and
/// optional linking to registered Family/Friend groups for 1-tap sync.
class BillSplitterScreen extends StatefulWidget {
  final void Function(double amount, String note)? onLogMyShare;
  final List<SpendGroup> groups;
  final UserProfile? currentUser;
  final PublishSplitToGroupCallback? onPublishToGroup;

  const BillSplitterScreen({
    super.key,
    this.onLogMyShare,
    this.groups = const [],
    this.currentUser,
    this.onPublishToGroup,
  });

  @override
  State<BillSplitterScreen> createState() => _BillSplitterScreenState();
}

class _BillSplitterScreenState extends State<BillSplitterScreen> {
  final _titleController = TextEditingController();
  final _equalAmountController = TextEditingController();
  final List<_EditableParticipant> _customParticipants = [];

  SplitMode _mode = SplitMode.equal;
  int _equalCount = 3;
  bool _includeSc10 = true;
  bool _includeSst6 = true;
  String _selectedMyId = 'p_0';
  int _nextId = 3;
  bool _seededNames = false;
  SpendGroup? _selectedGroup;
  final Set<String> _selectedMemberUids = {};
  bool _isPublishing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seededNames) {
      _seededNames = true;
      final l10n = context.l10n;
      _customParticipants.addAll([
        _EditableParticipant(id: 'p_0', name: l10n.splitterMeDefault),
        _EditableParticipant(id: 'p_1', name: l10n.splitterFriendDefault(1)),
        _EditableParticipant(id: 'p_2', name: l10n.splitterFriendDefault(2)),
      ]);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _equalAmountController.dispose();
    for (final p in _customParticipants) {
      p.dispose();
    }
    super.dispose();
  }

  String _currencyCode(BuildContext context) {
    try {
      return context.watch<SettingsViewModel>().currencyCode;
    } catch (_) {
      return SpendWiseFormatters.activeCurrencyCode;
    }
  }

  void _selectGroup(SpendGroup? group) {
    setState(() {
      _selectedGroup = group;
      _selectedMemberUids.clear();
      if (group != null) {
        _selectedMemberUids.addAll(group.members.keys);
        final myUid = widget.currentUser?.uid;
        if (myUid != null && _selectedMemberUids.contains(myUid)) {
          _selectedMyId = myUid;
        }
        // Populate custom participant rows with real member names.
        for (final p in _customParticipants) {
          p.dispose();
        }
        _customParticipants
          ..clear()
          ..addAll([
            for (final m in group.members.values)
              _EditableParticipant(id: m.uid, name: m.name),
          ]);
      } else {
        final l10n = context.l10n;
        for (final p in _customParticipants) {
          p.dispose();
        }
        _customParticipants
          ..clear()
          ..addAll([
            _EditableParticipant(id: 'p_0', name: l10n.splitterMeDefault),
            _EditableParticipant(id: 'p_1', name: l10n.splitterFriendDefault(1)),
            _EditableParticipant(id: 'p_2', name: l10n.splitterFriendDefault(2)),
          ]);
        _selectedMyId = 'p_0';
      }
    });
  }

  Future<void> _publishToGroup(
    BillSplitCalculation calc,
    String currency,
  ) async {
    final group = _selectedGroup;
    final publisher = widget.onPublishToGroup;
    if (group == null || publisher == null || _isPublishing) return;
    final l10n = context.l10n;
    if (calc.grandTotal <= 0) {
      _showSnack(l10n.splitterZeroWarning);
      return;
    }
    setState(() => _isPublishing = true);
    try {
      await publisher(
        group: group,
        title: _titleController.text.trim(),
        calculation: calc,
        currencyCode: currency,
        includeSc10: _includeSc10,
        includeSst6: _includeSst6,
        mode: _mode,
      );
      if (!mounted) return;
      _showSnack(l10n.splitterSentToGroupMsg(group.name));
    } catch (_) {
      if (!mounted) return;
      _showSnack(l10n.groupsPublishFailed);
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  BillSplitCalculation _compute(BuildContext context) {
    final l10n = context.l10n;
    final linked = _selectedGroup;
    if (_mode == SplitMode.equal) {
      final raw = (double.tryParse(_equalAmountController.text.trim()) ?? 0.0)
          .clamp(0.0, FinanceViewModel.maxTransactionAmount);
      final diners = linked != null
          ? [
              for (final m in linked.members.values)
                if (_selectedMemberUids.contains(m.uid))
                  BillParticipant(id: m.uid, name: m.name),
            ]
          : [
              for (int i = 0; i < _equalCount; i++)
                BillParticipant(
                  id: 'p_$i',
                  name: i == 0
                      ? l10n.splitterMeDefault
                      : l10n.splitterFriendDefault(i),
                ),
            ];
      return BillSplitterService.calculate(
        mode: SplitMode.equal,
        equalSubtotal: raw,
        participants: diners,
        includeServiceCharge10: _includeSc10,
        includeSst6: _includeSst6,
      );
    }

    final diners = [
      for (final p in _customParticipants)
        if (linked == null || _selectedMemberUids.contains(p.id))
          BillParticipant(
            id: p.id,
            name: p.nameController.text.trim().isNotEmpty
                ? p.nameController.text.trim()
                : l10n.splitterFriendDefault(1),
            customSubtotal:
                (double.tryParse(p.amountController.text.trim()) ?? 0.0)
                    .clamp(0.0, FinanceViewModel.maxTransactionAmount),
          ),
    ];
    return BillSplitterService.calculate(
      mode: SplitMode.custom,
      equalSubtotal: 0,
      participants: diners,
      includeServiceCharge10: _includeSc10,
      includeSst6: _includeSst6,
    );
  }

  void _addCustomPerson() {
    final l10n = context.l10n;
    if (_customParticipants.length >= 20) return;
    setState(() {
      final idx = _nextId++;
      _customParticipants.add(
        _EditableParticipant(
          id: 'p_$idx',
          name: l10n.splitterFriendDefault(_customParticipants.length),
        ),
      );
    });
  }

  void _removeCustomPerson(int index) {
    if (_customParticipants.length <= 2) return;
    setState(() {
      final removed = _customParticipants.removeAt(index);
      if (_selectedMyId == removed.id) {
        _selectedMyId = _customParticipants.first.id;
      }
      removed.dispose();
    });
  }

  Future<void> _copySummary(BillSplitCalculation calc, String currency) async {
    final l10n = context.l10n;
    if (calc.grandTotal <= 0) {
      _showSnack(l10n.splitterZeroWarning);
      return;
    }
    final lang = Localizations.localeOf(context).languageCode;
    final text = BillSplitterService.formatShareSummary(
      calc: calc,
      title: _titleController.text,
      currencyCode: currency,
      languageCode: lang,
      includeServiceCharge10: _includeSc10,
      includeSst6: _includeSst6,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _showSnack(l10n.splitterCopied);
  }

  Future<void> _shareSummary(BillSplitCalculation calc, String currency) async {
    final l10n = context.l10n;
    if (calc.grandTotal <= 0) {
      _showSnack(l10n.splitterZeroWarning);
      return;
    }
    final lang = Localizations.localeOf(context).languageCode;
    final text = BillSplitterService.formatShareSummary(
      calc: calc,
      title: _titleController.text,
      currencyCode: currency,
      languageCode: lang,
      includeServiceCharge10: _includeSc10,
      includeSst6: _includeSst6,
    );
    await SharePlus.instance.share(ShareParams(text: text));
  }

  void _logMyShare(BillSplitCalculation calc) {
    final l10n = context.l10n;
    final myShare = calc.shares.firstWhere(
      (s) => s.id == _selectedMyId,
      orElse: () => calc.shares.isNotEmpty
          ? calc.shares.first
          : const SplitPersonResult(
              id: '',
              name: '',
              subtotal: 0,
              serviceCharge: 0,
              sst: 0,
              total: 0,
            ),
    );
    if (myShare.total <= 0) {
      _showSnack(l10n.splitterZeroWarning);
      return;
    }
    final venue = _titleController.text.trim();
    final note = venue.isNotEmpty
        ? '${l10n.splitterNotePrefix}: $venue'
        : l10n.splitterNotePrefix;
    widget.onLogMyShare?.call(myShare.total, note);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currency = _currencyCode(context);
    final prefix = SpendWiseFormatters.currencyPrefix(currencyCode: currency);
    final calc = _compute(context);
    String fmt(double v) =>
        SpendWiseFormatters.formatMoney(v, currencyCode: currency);

    final validMyId = calc.shares.any((s) => s.id == _selectedMyId)
        ? _selectedMyId
        : (calc.shares.isNotEmpty ? calc.shares.first.id : '');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.splitterTitle)),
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
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.groups.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.splitterLinkGroupTitle,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text(l10n.splitterNoGroup),
                                selected: _selectedGroup == null,
                                onSelected: (_) => _selectGroup(null),
                              ),
                              for (final g in widget.groups)
                                ChoiceChip(
                                  label: Text(g.name),
                                  selected: _selectedGroup?.id == g.id,
                                  onSelected: (_) => _selectGroup(g),
                                ),
                            ],
                          ),
                          if (_selectedGroup != null) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final m in _selectedGroup!.members.values)
                                  FilterChip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(m.name),
                                    selected:
                                        _selectedMemberUids.contains(m.uid),
                                    onSelected: (sel) {
                                      setState(() {
                                        if (sel) {
                                          _selectedMemberUids.add(m.uid);
                                        } else if (_selectedMemberUids.length >
                                            1) {
                                          _selectedMemberUids.remove(m.uid);
                                        }
                                      });
                                    },
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.words,
                          maxLength: 48,
                          decoration: InputDecoration(
                            labelText: l10n.splitterVenueLabel,
                            hintText: l10n.splitterVenueHint,
                            counterText: '',
                            prefixIcon: const Icon(Icons.restaurant_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<SplitMode>(
                          segments: [
                            ButtonSegment(
                              value: SplitMode.equal,
                              label: Text(
                                l10n.splitterModeEqual,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ButtonSegment(
                              value: SplitMode.custom,
                              label: Text(
                                l10n.splitterModeCustom,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          selected: {_mode},
                          onSelectionChanged: (set) {
                            setState(() => _mode = set.first);
                          },
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilterChip(
                              label: Text(l10n.splitterSc10),
                              selected: _includeSc10,
                              onSelected: (v) => setState(() => _includeSc10 = v),
                            ),
                            FilterChip(
                              label: Text(l10n.splitterSst6),
                              selected: _includeSst6,
                              onSelected: (v) => setState(() => _includeSst6 = v),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_mode == SplitMode.equal)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _equalAmountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              labelText: l10n.splitterTotalBillLabel(currency),
                              prefixText: prefix,
                              hintText: '0.00',
                            ),
                          ),
                          if (_selectedGroup == null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.splitterPeopleCount(_equalCount),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton.outlined(
                                  onPressed: _equalCount > 2
                                      ? () => setState(() {
                                            _equalCount--;
                                            if (validMyId == 'p_$_equalCount') {
                                              _selectedMyId = 'p_0';
                                            }
                                          })
                                      : null,
                                  icon: const Icon(Icons.remove_rounded),
                                ),
                                const SizedBox(width: 8),
                                IconButton.outlined(
                                  onPressed: _equalCount < 20
                                      ? () => setState(() => _equalCount++)
                                      : null,
                                  icon: const Icon(Icons.add_rounded),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: SpendWiseTheme.elevatedCard(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (rowIdx, p) in _customParticipants
                              .where(
                                (p) =>
                                    _selectedGroup == null ||
                                    _selectedMemberUids.contains(p.id),
                              )
                              .indexed) ...[
                            if (rowIdx > 0) const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: TextField(
                                    controller: p.nameController,
                                    readOnly: _selectedGroup != null,
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      labelText: '#${rowIdx + 1}',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: TextField(
                                    controller: p.amountController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d{0,2}'),
                                      ),
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      prefixText: prefix,
                                      hintText: '0.00',
                                    ),
                                  ),
                                ),
                                if (_selectedGroup == null &&
                                    _customParticipants.length > 2)
                                  IconButton(
                                    color: scheme.error,
                                    onPressed: () => _removeCustomPerson(
                                      _customParticipants.indexOf(p),
                                    ),
                                    icon: const Icon(
                                      Icons.remove_circle_outline_rounded,
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (_selectedGroup == null) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _customParticipants.length < 20
                                  ? _addCustomPerson
                                  : null,
                              icon: const Icon(Icons.person_add_alt_1_rounded),
                              label: Text(l10n.splitterAddPerson),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TotalRow(
                          label: l10n.splitterSubtotal,
                          value: fmt(calc.subtotal),
                        ),
                        if (_includeSc10) ...[
                          const SizedBox(height: 4),
                          _TotalRow(
                            label: l10n.splitterSc10,
                            value: fmt(calc.serviceCharge),
                          ),
                        ],
                        if (_includeSst6) ...[
                          const SizedBox(height: 4),
                          _TotalRow(
                            label: l10n.splitterSst6,
                            value: fmt(calc.sst),
                          ),
                        ],
                        const Divider(height: 20),
                        _TotalRow(
                          label: l10n.splitterGrandTotal,
                          value: fmt(calc.grandTotal),
                          emphasize: true,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.splitterBreakdownTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.splitterSelectMyShare,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final share in calc.shares)
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _selectedMyId = share.id),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: validMyId == share.id
                                    ? scheme.primaryContainer
                                        .withValues(alpha: 0.6)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: validMyId == share.id
                                      ? scheme.primary
                                      : scheme.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    validMyId == share.id
                                        ? Icons.radio_button_checked_rounded
                                        : Icons.radio_button_off_rounded,
                                    size: 18,
                                    color: validMyId == share.id
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      share.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    fmt(share.total),
                                    style: SpendWiseTheme.tabular(
                                      theme.textTheme.titleSmall!.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: validMyId == share.id
                                            ? scheme.primary
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _copySummary(calc, currency),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: Text(l10n.splitterCopy),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _shareSummary(calc, currency),
                        icon: const Icon(Icons.ios_share_rounded, size: 18),
                        label: Text(l10n.splitterShare),
                      ),
                    ],
                  ),
                  if (_selectedGroup != null &&
                      widget.onPublishToGroup != null) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _isPublishing
                          ? null
                          : () => _publishToGroup(calc, currency),
                      icon: const Icon(Icons.group_add_rounded, size: 20),
                      label: Text(l10n.splitterSendToGroupBtn),
                    ),
                  ],
                  if (widget.onLogMyShare != null) ...[
                    const SizedBox(height: 10),
                    (_selectedGroup != null && widget.onPublishToGroup != null)
                        ? OutlinedButton.icon(
                            onPressed: () => _logMyShare(calc),
                            icon: const Icon(Icons.add_task_rounded, size: 20),
                            label: Text(l10n.splitterLogMyShare),
                          )
                        : FilledButton.icon(
                            onPressed: () => _logMyShare(calc),
                            icon: const Icon(Icons.add_task_rounded, size: 20),
                            label: Text(l10n.splitterLogMyShare),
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
}

class _EditableParticipant {
  final String id;
  final TextEditingController nameController;
  final TextEditingController amountController;

  _EditableParticipant({
    required this.id,
    required String name,
  })  : nameController = TextEditingController(text: name),
        amountController = TextEditingController();

  void dispose() {
    nameController.dispose();
    amountController.dispose();
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Text(
          value,
          style: SpendWiseTheme.tabular(
            style!.copyWith(
              color: emphasize ? theme.colorScheme.primary : null,
            ),
          ),
        ),
      ],
    );
  }
}
