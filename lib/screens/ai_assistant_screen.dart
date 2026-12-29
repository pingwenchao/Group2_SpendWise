import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/user_profile.dart';
import '../services/ai_advisor_service.dart';
import '../services/ledger_context_builder.dart';
import '../services/quota_service.dart';
import '../services/tts_summary_service.dart';
import '../theme/spendwise_theme.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/ios_components.dart';

/// Multi-turn AI Financial Advisor chat grounded strictly in the user's exact
/// local ledger figures, backed by Gemini 3.5 Flash Lite with automatic Offline
/// Smart Mode fallback and per-message TTS read-aloud.
class AiAssistantScreen extends StatefulWidget {
  final UserProfile user;
  final AiAdvisorService aiService;
  final VoidCallback onOpenPlans;
  final Future<bool> Function(QuickExpenseParseResult parsed)?
      onQuickLogExpense;

  const AiAssistantScreen({
    super.key,
    required this.user,
    required this.aiService,
    required this.onOpenPlans,
    this.onQuickLogExpense,
  });

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<AiChatMessage> _messages = [];
  final Set<String> _loggedMessageIds = {};
  TtsSummaryService? _tts;
  bool _isThinking = false;
  int _msgSeq = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _tts = context.read<TtsSummaryService>();
    } catch (_) {
      _tts = null;
    }
  }

  @override
  void dispose() {
    if (_tts?.isSpeaking == true) {
      unawaited(_tts!.stop());
    }
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendQuestion(String rawText) async {
    final question = rawText.trim();
    if (question.isEmpty || _isThinking) return;

    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final quotaService = context.read<QuotaService>();
    final financeVm = context.read<FinanceViewModel>();
    final settingsVm = context.read<SettingsViewModel>();

    final allowed = await quotaService.canUseAiChat(widget.user);
    if (!mounted) return;
    if (!allowed) {
      await _showQuotaExhaustedDialog(l10n);
      return;
    }

    _inputController.clear();
    final userMsg = AiChatMessage(
      id: 'm_${++_msgSeq}',
      isUser: true,
      text: question,
      timestamp: DateTime.now(),
    );
    setState(() {
      _messages.add(userMsg);
      _isThinking = true;
    });
    _scrollToBottom();

    final summaryContext = LedgerContextBuilder.fromFinanceViewModel(
      financeVm,
      currencyCode: settingsVm.currencyCode,
    );
    final byok = await quotaService.getUserGeminiApiKey(uid: widget.user.uid);

    final reply = await widget.aiService.askLedgerQuestion(
      question: question,
      context: summaryContext,
      history: _messages.sublist(0, _messages.length - 1),
      languageCode: lang,
      overrideApiKey: byok,
    );

    if (reply.usedCloudAi) {
      await quotaService.consumeAiChat(widget.user);
    }

    QuickExpenseParseResult? quickDraft;
    if (widget.onQuickLogExpense != null &&
        AiAdvisorService.looksLikeQuickLogIntent(question)) {
      final draft = AiAdvisorService.parseQuickExpenseOffline(
        text: question,
        categoryNames: [for (final c in financeVm.categories) c.name],
        baseCurrencyCode: settingsVm.currencyCode,
        now: DateTime.now(),
      );
      if (draft.isSuccess) {
        quickDraft = draft;
      }
    }

    if (!mounted) return;
    setState(() {
      _messages.add(
        AiChatMessage(
          id: 'm_${++_msgSeq}',
          isUser: false,
          text: reply.text,
          timestamp: DateTime.now(),
          isOfflineFallback: !reply.usedCloudAi,
          suggestedExpense: quickDraft,
        ),
      );
      _isThinking = false;
    });
    _scrollToBottom();
  }

  Future<void> _handleChatQuickLog(AiChatMessage msg) async {
    final draft = msg.suggestedExpense;
    final callback = widget.onQuickLogExpense;
    if (draft == null ||
        callback == null ||
        _loggedMessageIds.contains(msg.id)) {
      return;
    }
    final ok = await callback(draft);
    if (!mounted || !ok) return;
    setState(() => _loggedMessageIds.add(msg.id));
  }

  Future<void> _showQuotaExhaustedDialog(dynamic l10n) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(dialogContext.l10n.aiQuotaExhaustedTitle),
        content: Text(dialogContext.l10n.aiQuotaExhaustedChat),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.commonClose),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              widget.onOpenPlans();
            },
            child: Text(dialogContext.l10n.goalsUpgradeBtn),
          ),
        ],
      ),
    );
  }

  Future<void> _openApiKeyDialog() async {
    final quotaService = context.read<QuotaService>();
    final existing = await quotaService.getUserGeminiApiKey(uid: widget.user.uid);
    if (!mounted) return;
    final controller = TextEditingController(text: existing ?? '');
    bool obscure = true;

    final action = await showDialog<({bool clear, String? value})>(
      context: context,
      builder: (dialogContext) {
        final dL10n = dialogContext.l10n;
        return StatefulBuilder(
          builder: (context, setModalState) => AlertDialog(
            scrollable: true,
            title: Text(dL10n.aiByokTitle),
            content: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    dL10n.aiByokDesc,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          height: 1.4,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: obscure,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: dL10n.aiByokLabel,
                      hintText: dL10n.aiByokHint,
                      suffixIcon: IconButton(
                        tooltip: obscure
                            ? dL10n.authShowPassword
                            : dL10n.authHidePassword,
                        icon: Icon(
                          obscure
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                        onPressed: () => setModalState(() => obscure = !obscure),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop((clear: true, value: null)),
                child: Text(dL10n.commonClear),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(dL10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(
                  (clear: false, value: controller.text.trim()),
                ),
                child: Text(dL10n.commonSave),
              ),
            ],
          ),
        );
      },
    );

    controller.dispose();
    if (action == null || !mounted) return;
    final l10n = context.l10n;
    if (action.clear || (action.value?.isEmpty ?? true)) {
      await quotaService.setUserGeminiApiKey(null, uid: widget.user.uid);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.aiByokCleared)));
      }
    } else {
      await quotaService.setUserGeminiApiKey(
        action.value,
        uid: widget.user.uid,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.aiByokSaved)));
      }
    }
  }

  Future<void> _speakReply(String text) async {
    final tts = context.read<TtsSummaryService>();
    final lang = Localizations.localeOf(context).languageCode;
    if (tts.isSpeaking) {
      await tts.stop();
      return;
    }
    await tts.speakSummary(text, languageCode: lang);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final quotaService = context.watch<QuotaService>();
    final snapshot = quotaService.currentSnapshot;
    final isDark = theme.brightness == Brightness.dark;
    final isUnlimitedChat =
        snapshot?.limits.monthlyAiChats == null && snapshot != null
            ? true
            : (snapshot == null && widget.user.isUltra);
    final isUnlimitedScan =
        snapshot?.limits.monthlyAiScans == null && snapshot != null
            ? true
            : (snapshot == null && widget.user.isUltra);
    final chatBadge = snapshot?.formatChatRemainingBadge(
          unlimitedLabel: l10n.quotaUnlimitedCalls,
          formatLeft: l10n.quotaLeftShort,
        ) ??
        (widget.user.isUltra
            ? l10n.quotaUnlimitedCalls
            : l10n.quotaLeftShort(
                QuotaService.limitsFor(widget.user.planTier).monthlyAiChats ??
                    0,
                QuotaService.limitsFor(widget.user.planTier).monthlyAiChats ??
                    0,
              ));
    final scanBadge = snapshot?.formatScanRemainingBadge(
          unlimitedLabel: l10n.quotaUnlimitedCalls,
          formatLeft: l10n.quotaLeftShort,
        ) ??
        (widget.user.isUltra
            ? l10n.quotaUnlimitedCalls
            : l10n.quotaLeftShort(
                QuotaService.limitsFor(widget.user.planTier).monthlyAiScans ??
                    0,
                QuotaService.limitsFor(widget.user.planTier).monthlyAiScans ??
                    0,
              ));
    final hasCloudKey = widget.aiService.hasEffectiveApiKey(
      overrideApiKey: quotaService.cachedCustomApiKey,
    );
    final amberFg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final amberBg =
        isDark ? const Color(0x2EF59E0B) : const Color(0xFFFFF5E5);

    final prompts = [
      l10n.aiPromptSpend,
      l10n.aiPromptTop,
      l10n.aiPromptBudget,
      l10n.aiPromptSave,
    ];

    return Scaffold(
      appBar: AppBar(
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.aiTitle,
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
                  color: isUnlimitedChat
                      ? amberBg
                      : SpendWiseTheme.mintSoft(context),
                  borderRadius:
                      BorderRadius.circular(SpendWiseTheme.pillRadius),
                ),
                child: Text(
                  chatBadge,
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isUnlimitedChat ? amberFg : scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          AppleHeaderIconButton(
            icon: Icons.key_rounded,
            tooltip: l10n.aiByokTooltip,
            onPressed: _openApiKeyDialog,
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  SpendWiseTheme.pageHorizontalPadding,
                  10,
                  SpendWiseTheme.pageHorizontalPadding,
                  16,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.heroAuroraDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: SpendWiseTheme.mintSoft(context),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: scheme.primary,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.aiTitle,
                                    style: TextStyle(
                                      color: scheme.onSurface,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.aiSubtitle,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 12.5,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (hasCloudKey)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: SpendWiseTheme.mintSoft(context),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  l10n.aiBadgeGemini,
                                  style: TextStyle(
                                    color: scheme.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else
                              Semantics(
                                button: true,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _openApiKeyDialog,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: amberBg,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.key_rounded,
                                          size: 13,
                                          color: amberFg,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            l10n.aiOfflineTapHint,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: amberFg,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isUnlimitedChat
                                    ? amberBg
                                    : SpendWiseTheme.tonalFill(context),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                l10n.aiChatQuotaChip(chatBadge),
                                style: TextStyle(
                                  color: isUnlimitedChat
                                      ? amberFg
                                      : scheme.onSurface,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isUnlimitedScan
                                    ? amberBg
                                    : SpendWiseTheme.tonalFill(context),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                l10n.aiScanQuotaChip(scanBadge),
                                style: TextStyle(
                                  color: isUnlimitedScan
                                      ? amberFg
                                      : scheme.onSurface,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final prompt in prompts)
                        ActionChip(
                          avatar: const Icon(Icons.bolt_rounded, size: 16),
                          label: Text(prompt),
                          onPressed: _isThinking
                              ? null
                              : () => unawaited(_sendQuestion(prompt)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final msg in _messages) ...[
                    _ChatBubble(
                      message: msg,
                      isExpenseLogged: _loggedMessageIds.contains(msg.id),
                      onQuickLog: msg.suggestedExpense != null &&
                              widget.onQuickLogExpense != null
                          ? () => unawaited(_handleChatQuickLog(msg))
                          : null,
                      onSpeak: msg.isUser
                          ? null
                          : () => unawaited(_speakReply(msg.text)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_isThinking)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: SpendWiseTheme.elevatedCard(context),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              l10n.aiThinking,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Material(
              color: theme.cardTheme.color,
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        enabled: !_isThinking,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (val) => unawaited(_sendQuestion(val)),
                        decoration: InputDecoration(
                          hintText: l10n.aiInputHint,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      onPressed: _isThinking
                          ? null
                          : () => unawaited(_sendQuestion(_inputController.text)),
                      icon: const Icon(Icons.send_rounded, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final AiChatMessage message;
  final bool isExpenseLogged;
  final VoidCallback? onQuickLog;
  final VoidCallback? onSpeak;

  const _ChatBubble({
    required this.message,
    this.isExpenseLogged = false,
    this.onQuickLog,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: isUser ? scheme.primary : theme.cardTheme.color,
            borderRadius: BorderRadius.circular(18),
            border: isUser ? null : Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser ? scheme.onPrimary : scheme.onSurface,
                  height: 1.4,
                ),
              ),
              if (!isUser && message.suggestedExpense != null && onQuickLog != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: isExpenseLogged ? null : onQuickLog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isExpenseLogged
                          ? SpendWiseTheme.tonalFill(context)
                          : SpendWiseTheme.mintSoft(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isExpenseLogged
                            ? scheme.outlineVariant
                            : scheme.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isExpenseLogged
                              ? Icons.check_circle_rounded
                              : Icons.auto_awesome_rounded,
                          size: 15,
                          color: isExpenseLogged
                              ? scheme.onSurfaceVariant
                              : scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            isExpenseLogged
                                ? l10n.aiChatLoggedDone
                                : l10n.aiChatQuickLogBtn(
                                    '${message.suggestedExpense!.currencyCode ?? ''} '
                                            '${message.suggestedExpense!.amount!.toStringAsFixed(2)}'
                                        .trim(),
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: isExpenseLogged
                                  ? scheme.onSurfaceVariant
                                  : scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (!isUser) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        message.isOfflineFallback
                            ? l10n.aiBadgeOffline
                            : l10n.aiBadgeGemini,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onSpeak != null) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: onSpeak,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.volume_up_rounded,
                            size: 16,
                            semanticLabel: l10n.aiReadAloud,
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 2),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: message.text));
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(content: Text(l10n.aiReplyCopied)),
                          );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.copy_rounded,
                          size: 15,
                          semanticLabel: l10n.aiCopyReply,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
