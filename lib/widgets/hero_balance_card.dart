import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

/// Bright pure-white Hero wallet card with a delicate top-right radial mint
/// aurora glow (SpendWise 3.0 Mint Aura Fintech).
///
/// Replaces gloomy dark surfaces in light mode with crisp charcoal tabular
/// numbers, soft month capsule, gradient budget bar, and unified Income /
/// Expenses row.
class HeroBalanceCard extends StatelessWidget {
  final String monthLabel;
  final String netBalanceText;
  final double? netBalanceValue;
  final String? currencyCode;
  final String incomeText;
  final String expenseText;

  /// Share of the overall budget used (0.0 - 1.0), or null without a budget.
  final double? budgetProgress;
  final SpendWiseStatus status;
  final String statusLabel;

  /// Optional membership pill (e.g. `PRO` / `ULTRA`) placed cleanly on the card
  /// instead of crowding the Dashboard AppBar.
  final String? planBadgeLabel;

  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  /// Hides the read-aloud button when null.
  final VoidCallback? onSpeakSummary;
  final bool isSpeaking;

  const HeroBalanceCard({
    super.key,
    required this.monthLabel,
    required this.netBalanceText,
    this.netBalanceValue,
    this.currencyCode,
    required this.incomeText,
    required this.expenseText,
    this.budgetProgress,
    required this.status,
    required this.statusLabel,
    this.planBadgeLabel,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.onSpeakSummary,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    final progress = budgetProgress;
    final badge = planBadgeLabel?.trim();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        isDark ? SpendWiseTheme.darkOutline : SpendWiseTheme.lightOutline;

    return Container(
      decoration: SpendWiseTheme.heroAuroraDecoration(context),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopRow(context, badge),
              const SizedBox(height: 18),
              _buildBalance(context),
              if (progress != null && progress.isFinite) ...[
                const SizedBox(height: 16),
                _BudgetProgressBar(
                  progress: progress,
                  status: status,
                ),
              ],
              const SizedBox(height: 16),
              Container(height: 0.5, color: dividerColor),
              const SizedBox(height: 14),
              _UnifiedMetricsStrip(
                incomeLabel: context.l10n.commonIncome,
                incomeAmount: incomeText,
                expenseLabel: context.l10n.commonExpenses,
                expenseAmount: expenseText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopRow(BuildContext context, String? badge) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final pillFill = SpendWiseTheme.tonalFill(context);
    final amberFg = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final amberBg =
        isDark ? const Color(0x2EF59E0B) : const Color(0xFFFFF5E5);

    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: pillFill,
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onPreviousMonth,
                  tooltip: l10n.commonPreviousMonth,
                  color: scheme.onSurface.withValues(alpha: 0.8),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 34,
                  ),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(32, 34),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 19,
                    semanticLabel: l10n.commonPreviousMonth,
                  ),
                ),
                Flexible(
                  child: Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        monthLabel,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onNextMonth,
                  tooltip: l10n.commonNextMonth,
                  color: scheme.onSurface.withValues(alpha: 0.8),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 34,
                  ),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(32, 34),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    semanticLabel: l10n.commonNextMonth,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (badge != null && badge.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: amberBg,
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            ),
            child: Text(
              badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: amberFg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (onSpeakSummary != null) const SizedBox(width: 6),
        ],
        if (onSpeakSummary != null)
          _SpeakButton(isSpeaking: isSpeaking, onPressed: onSpeakSummary!),
      ],
    );
  }

  Widget _buildBalance(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            label: '${l10n.heroNetBalance} $netBalanceText',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.heroNetBalance,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: netBalanceValue != null
                        ? TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: netBalanceValue!),
                            duration: const Duration(milliseconds: 420),
                            curve: Curves.easeOutCubic,
                            builder: (_, animatedVal, _) => Text(
                              SpendWiseFormatters.formatMoney(
                                animatedVal,
                                currencyCode: currencyCode,
                              ),
                              maxLines: 1,
                              style: SpendWiseTheme.tabular(
                                TextStyle(
                                  color: scheme.onSurface,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.4,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            netBalanceText,
                            maxLines: 1,
                            style: SpendWiseTheme.tabular(
                              TextStyle(
                                color: scheme.onSurface,
                                fontSize: 38,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -1.4,
                                height: 1.1,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          StatusBadge.fromBudgetStatus(
            context,
            status,
            overrideLabel: statusLabel,
            onDark: false,
          ),
        ],
      ),
    );
  }
}

class _SpeakButton extends StatelessWidget {
  final bool isSpeaking;
  final VoidCallback onPressed;

  const _SpeakButton({required this.isSpeaking, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final label = isSpeaking ? l10n.heroStopReading : l10n.heroReadSummary;

    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      style: IconButton.styleFrom(
        minimumSize: const Size(34, 34),
        maximumSize: const Size(34, 34),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor:
            isSpeaking ? scheme.primary : SpendWiseTheme.tonalFill(context),
        foregroundColor: isSpeaking ? scheme.onPrimary : scheme.onSurface,
      ),
      icon: Icon(
        isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
        size: 17,
        semanticLabel: label,
      ),
    );
  }
}

class _BudgetProgressBar extends StatelessWidget {
  final double progress;
  final SpendWiseStatus status;

  const _BudgetProgressBar({required this.progress, required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final clamped = progress.clamp(0.0, 1.0);
    final percent = '${(progress * 100).round()}%';
    final useGradient = status == SpendWiseStatus.onTrack;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        container: true,
        label: '${l10n.heroMonthlyBudgetUsed} $percent',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.heroMonthlyBudgetUsed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    percent,
                    style: SpendWiseTheme.tabular(
                      TextStyle(
                        color: status.color(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
                child: Container(
                  height: 6,
                  width: double.infinity,
                  color: SpendWiseTheme.tonalFill(context),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: clamped,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient:
                            useGradient ? SpendWiseTheme.primaryGradient : null,
                        color: useGradient ? null : status.color(context),
                        borderRadius: BorderRadius.circular(
                          SpendWiseTheme.pillRadius,
                        ),
                      ),
                    ),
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

class _UnifiedMetricsStrip extends StatelessWidget {
  final String incomeLabel;
  final String incomeAmount;
  final String expenseLabel;
  final String expenseAmount;

  const _UnifiedMetricsStrip({
    required this.incomeLabel,
    required this.incomeAmount,
    required this.expenseLabel,
    required this.expenseAmount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        isDark ? SpendWiseTheme.darkOutline : SpendWiseTheme.lightOutline;
    final scheme = Theme.of(context).colorScheme;
    final incomeColor = SpendWiseStatus.onTrack.color(context);
    final expenseColor = SpendWiseStatus.overBudget.color(context);

    return IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            child: _MetricColumn(
              label: incomeLabel,
              amount: incomeAmount,
              amountColor: incomeColor,
              icon: Icons.arrow_downward_rounded,
              iconColor: incomeColor,
              iconBg: incomeColor.withValues(alpha: isDark ? 0.18 : 0.12),
            ),
          ),
          Container(
            width: 0.5,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: dividerColor,
          ),
          Expanded(
            child: _MetricColumn(
              label: expenseLabel,
              amount: expenseAmount,
              amountColor: scheme.onSurface,
              icon: Icons.arrow_upward_rounded,
              iconColor: expenseColor,
              iconBg: expenseColor.withValues(alpha: isDark ? 0.18 : 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String amount;
  final Color amountColor;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _MetricColumn({
    required this.label,
    required this.amount,
    required this.amountColor,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: '$label $amount',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, size: 14, color: iconColor),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount,
                      maxLines: 1,
                      style: SpendWiseTheme.tabular(
                        TextStyle(
                          color: amountColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
