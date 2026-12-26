import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

/// Apple Card / Wise obsidian-emerald gradient wallet card shown at the top
/// of the Dashboard.
///
/// All amounts arrive already formatted (e.g. `RM 1,245.50`), so this widget
/// only handles presentation and has no dependency on any ViewModel.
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

    return Container(
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.heroGradient,
        borderRadius: BorderRadius.circular(SpendWiseTheme.heroRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
          width: 0.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F06201A),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle top-right specular sheen inspired by metal Apple Card finish.
          const Positioned(
            top: -80,
            right: -60,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(0x18FFFFFF),
                      Color(0x00FFFFFF),
                    ],
                  ),
                ),
                child: SizedBox(width: 240, height: 240),
              ),
            ),
          ),
          // Lets button ink ripples paint above the gradient.
          Material(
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
                      color: status.onDarkColor,
                    ),
                  ],
                  const SizedBox(height: 18),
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
        ],
      ),
    );
  }

  Widget _buildTopRow(BuildContext context, String? badge) {
    final l10n = context.l10n;
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: onPreviousMonth,
                  tooltip: l10n.commonPreviousMonth,
                  color: Colors.white.withValues(alpha: 0.9),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 36,
                  ),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(34, 36),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onNextMonth,
                  tooltip: l10n.commonNextMonth,
                  color: Colors.white.withValues(alpha: 0.9),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 36,
                  ),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(34, 36),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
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
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
              border: Border.all(
                color: const Color(0xFFFCD34D).withValues(alpha: 0.35),
                width: 0.7,
              ),
            ),
            child: Text(
              badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFFCD34D),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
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
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Shrinks very long amounts instead of cutting digits off.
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
                                const TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.2,
                                  height: 1.12,
                                ),
                              ),
                            ),
                          )
                        : Text(
                            netBalanceText,
                            maxLines: 1,
                            style: SpendWiseTheme.tabular(
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.2,
                                height: 1.12,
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
            onDark: true,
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
    final label = isSpeaking ? l10n.heroStopReading : l10n.heroReadSummary;

    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      constraints: const BoxConstraints.tightFor(width: 36, height: 36),
      style: IconButton.styleFrom(
        minimumSize: const Size(36, 36),
        maximumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor:
            isSpeaking ? Colors.white : Colors.white.withValues(alpha: 0.12),
        foregroundColor:
            isSpeaking ? SpendWiseTheme.deepEmerald : Colors.white,
      ),
      icon: Icon(
        isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
        size: 18,
        semanticLabel: label,
      ),
    );
  }
}

class _BudgetProgressBar extends StatelessWidget {
  final double progress;
  final Color color;

  const _BudgetProgressBar({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = '${(progress * 100).round()}%';
    final labelStyle = TextStyle(
      color: Colors.white.withValues(alpha: 0.72),
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );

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
                      style: labelStyle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    percent,
                    style: SpendWiseTheme.tabular(
                      labelStyle.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Single unified horizontal metric strip replacing nested glass boxes.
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _MetricColumn(
                label: incomeLabel,
                amount: incomeAmount,
                icon: Icons.arrow_downward_rounded,
                iconColor: SpendWiseStatus.onTrack.onDarkColor,
              ),
            ),
            Container(
              width: 0.5,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: Colors.white.withValues(alpha: 0.16),
            ),
            Expanded(
              child: _MetricColumn(
                label: expenseLabel,
                amount: expenseAmount,
                icon: Icons.arrow_upward_rounded,
                iconColor: const Color(0xFFFDA4AF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color iconColor;

  const _MetricColumn({
    required this.label,
    required this.amount,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label $amount',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: iconColor),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                amount,
                maxLines: 1,
                style: SpendWiseTheme.tabular(
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
