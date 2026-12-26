import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n_extensions.dart';
import '../models/user_profile.dart';
import '../services/ai_advisor_service.dart';
import '../services/financial_health_service.dart';
import '../services/ledger_context_builder.dart';
import '../services/quota_service.dart';
import '../services/tts_summary_service.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import '../viewmodels/finance_viewmodel.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Displays the 0–100 Financial Health Score, 4-factor breakdown, linear
/// month-end burn forecast, deterministic spending signals, and Ultra AI
/// anomaly diagnosis.
class FinancialHealthScreen extends StatefulWidget {
  final UserProfile user;
  final AiAdvisorService aiService;
  final VoidCallback onOpenPlans;

  const FinancialHealthScreen({
    super.key,
    required this.user,
    required this.aiService,
    required this.onOpenPlans,
  });

  @override
  State<FinancialHealthScreen> createState() => _FinancialHealthScreenState();
}

class _FinancialHealthScreenState extends State<FinancialHealthScreen> {
  TtsSummaryService? _tts;
  bool _isDiagnosing = false;
  String? _aiDiagnosisText;
  bool _usedCloudAi = false;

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
    super.dispose();
  }

  Future<void> _runUltraDiagnosis(
    FinancialHealthReport report,
    FinanceViewModel financeVm,
    SettingsViewModel settingsVm,
  ) async {
    if (_isDiagnosing) return;
    final lang = Localizations.localeOf(context).languageCode;
    final isZh = lang.startsWith('zh');
    final quotaService = context.read<QuotaService>();

    setState(() => _isDiagnosing = true);
    final summaryContext = LedgerContextBuilder.fromFinanceViewModel(
      financeVm,
      currencyCode: settingsVm.currencyCode,
    );
    final signals = (isZh ? report.anomaliesZh : report.anomaliesEn).join('; ');
    final prompt = isZh
        ? '请做一次简洁的财务健康与异常支出诊断。当前健康分 ${report.totalScore}/100（评级 ${report.grade}），'
            '预计月末支出 ${SpendWiseFormatters.formatMoney(report.forecast.projectedMonthEndExpense, currencyCode: report.currencyCode)}。'
            '检测到的异常信号：${signals.isEmpty ? "无" : signals}。'
            '请用 3 条简洁要点给出立即可执行的改进建议。'
        : 'Give a concise financial health and spending anomaly diagnosis. '
            'Score is ${report.totalScore}/100 (Grade ${report.grade}), '
            'projected month-end spend ${SpendWiseFormatters.formatMoney(report.forecast.projectedMonthEndExpense, currencyCode: report.currencyCode)}. '
            'Detected signals: ${signals.isEmpty ? "none" : signals}. '
            'Provide 3 concise, actionable student saving tips.';

    final byok = await quotaService.getUserGeminiApiKey(uid: widget.user.uid);
    final reply = await widget.aiService.askLedgerQuestion(
      question: prompt,
      context: summaryContext,
      history: const [],
      languageCode: lang,
      overrideApiKey: byok,
    );

    if (!mounted) return;
    setState(() {
      _aiDiagnosisText = reply.text;
      _usedCloudAi = reply.usedCloudAi;
      _isDiagnosing = false;
    });
  }

  Future<void> _speakDiagnosis(String text) async {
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
    final lang = Localizations.localeOf(context).languageCode;
    final isZh = lang.startsWith('zh');
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final financeVm = context.watch<FinanceViewModel>();
    final settingsVm = context.watch<SettingsViewModel>();
    final currency = settingsVm.currencyCode;
    final report = FinancialHealthService.evaluateFromViewModel(
      financeVm,
      currencyCode: currency,
    );
    final forecast = report.forecast;
    final anomalies = isZh ? report.anomaliesZh : report.anomaliesEn;
    String fmt(double v) =>
        SpendWiseFormatters.formatMoney(v, currencyCode: currency);

    final scoreColor = report.totalScore >= 70
        ? SpendWiseStatus.onTrack.color(context)
        : (report.totalScore >= 50
            ? SpendWiseStatus.nearLimit.color(context)
            : SpendWiseStatus.overBudget.color(context));

    String factorTitle(String id) => switch (id) {
          'savings' => l10n.healthFactorSavings,
          'budget' => l10n.healthFactorBudget,
          'pace' => l10n.healthFactorPace,
          _ => l10n.healthFactorConsistency,
        };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTitle)),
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
                  // 1. Score Hero Card (Mint Aura)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: SpendWiseTheme.heroAuroraDecoration(context),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 90,
                          height: 90,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox.square(
                                dimension: 84,
                                child: CircularProgressIndicator(
                                  value: (report.totalScore / 100.0)
                                      .clamp(0.0, 1.0),
                                  strokeWidth: 8,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor:
                                      SpendWiseTheme.tonalFill(context),
                                  color: scoreColor,
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${report.totalScore}',
                                    style: SpendWiseTheme.tabular(
                                      TextStyle(
                                        color: scheme.onSurface,
                                        fontSize: 25,
                                        height: 1.0,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '/100',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                SpendWiseFormatters.formatMonthLabel(
                                  report.monthKey,
                                  localeCode: lang,
                                ),
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.healthGradeLabel(report.grade),
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontSize: 22,
                                  letterSpacing: -0.4,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: (forecast.isProjectedOverLimit
                                          ? SpendWiseStatus.overBudget
                                              .color(context)
                                          : SpendWiseStatus.onTrack
                                              .color(context))
                                      .withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  forecast.isProjectedOverLimit
                                      ? l10n.healthPaceOver
                                      : l10n.healthPaceOk,
                                  style: TextStyle(
                                    color: forecast.isProjectedOverLimit
                                        ? SpendWiseStatus.overBudget
                                            .color(context)
                                        : SpendWiseStatus.onTrack
                                            .color(context),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. Month-End Burn Forecast Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.healthForecastTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (forecast.isProjectedOverLimit
                                        ? SpendWiseStatus.overBudget
                                            .color(context)
                                        : SpendWiseStatus.onTrack
                                            .color(context))
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                forecast.isProjectedOverLimit
                                    ? l10n.healthPaceOver
                                    : l10n.healthPaceOk,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: forecast.isProjectedOverLimit
                                      ? SpendWiseStatus.overBudget
                                          .color(context)
                                      : SpendWiseStatus.onTrack.color(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            _MetricPill(
                              label: l10n.healthSpentSoFar,
                              value: fmt(forecast.spentSoFar),
                            ),
                            _MetricPill(
                              label: l10n.healthDailyBurn,
                              value: fmt(forecast.dailyBurnRate),
                            ),
                            _MetricPill(
                              label: l10n.healthProjectedEnd,
                              value: fmt(forecast.projectedMonthEndExpense),
                            ),
                            _MetricPill(
                              label: l10n.healthDaysLeft(forecast.daysRemaining),
                              value: '${forecast.daysElapsed}/${forecast.daysElapsed + forecast.daysRemaining}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3. 4-Factor Breakdown Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.healthBreakdownTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final factor in report.factors) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  factorTitle(factor.id),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${factor.score}/${factor.maxScore}',
                                style: SpendWiseTheme.tabular(
                                  theme.textTheme.labelLarge!.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: scoreColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (factor.score / factor.maxScore)
                                  .clamp(0.0, 1.0),
                              minHeight: 7,
                              color: scoreColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isZh ? factor.detailZh : factor.detailEn,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 4. Local Spending Signals
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.healthAnomaliesTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (anomalies.isEmpty)
                          Text(
                            l10n.healthNoAnomalies,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: SpendWiseStatus.onTrack.color(context),
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else
                          for (final line in anomalies)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    size: 18,
                                    color:
                                        SpendWiseStatus.nearLimit.color(context),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(line)),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 5. Ultra AI Anomaly Diagnosis
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: SpendWiseTheme.elevatedCard(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: SpendWiseTheme.warmGold,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.healthUltraTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.user.isUltra
                              ? l10n.healthUltraDesc
                              : l10n.healthUltraLocked,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (widget.user.isUltra) ...[
                          FilledButton.icon(
                            onPressed: _isDiagnosing
                                ? null
                                : () => unawaited(
                                      _runUltraDiagnosis(
                                        report,
                                        financeVm,
                                        settingsVm,
                                      ),
                                    ),
                            icon: _isDiagnosing
                                ? const SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.psychology_rounded, size: 20),
                            label: Text(
                              _isDiagnosing
                                  ? l10n.healthUltraRunning
                                  : l10n.healthUltraBtn,
                            ),
                          ),
                          if (_aiDiagnosisText != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer
                                    .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _aiDiagnosisText!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _usedCloudAi
                                              ? l10n.aiBadgeGemini
                                              : l10n.aiBadgeOffline,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: l10n.aiReadAloud,
                                        onPressed: () => unawaited(
                                          _speakDiagnosis(_aiDiagnosisText!),
                                        ),
                                        icon: Icon(
                                          Icons.volume_up_rounded,
                                          size: 18,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ] else
                          OutlinedButton.icon(
                            onPressed: widget.onOpenPlans,
                            icon: const Icon(Icons.lock_rounded, size: 18),
                            label: Text(l10n.goalsUpgradeBtn),
                          ),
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
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;

  const _MetricPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: SpendWiseTheme.tabular(
              theme.textTheme.titleSmall!.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
