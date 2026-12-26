import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';
import 'status_badge.dart';

/// Emerald gradient wallet card shown at the top of the Dashboard.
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
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.onSpeakSummary,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    final progress = budgetProgress;

    return Container(
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.heroGradient,
        borderRadius: BorderRadius.circular(SpendWiseTheme.heroRadius),
        boxShadow: SpendWiseTheme.softCardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(top: -56, right: -40, child: _DecorRing(size: 176)),
          const Positioned(bottom: -72, left: -48, child: _DecorRing(size: 200)),
          // Lets button ink ripples paint above the gradient.
          Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopRow(context),
                  const SizedBox(height: 10),
                  _buildBalance(context),
                  if (progress != null && progress.isFinite) ...[
                    const SizedBox(height: 16),
                    _BudgetProgressBar(
                      progress: progress,
                      color: status.onDarkColor,
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Keeps both tiles equally tall when one amount shrinks.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _GlassTile(
                            label: context.l10n.commonIncome,
                            amount: incomeText,
                            icon: Icons.arrow_downward_rounded,
                            iconColor: SpendWiseStatus.onTrack.onDarkColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _GlassTile(
                            label: context.l10n.commonExpenses,
                            amount: expenseText,
                            icon: Icons.arrow_upward_rounded,
                            iconColor: const Color(0xFFFDA4AF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopRow(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              IconButton(
                onPressed: onPreviousMonth,
                tooltip: l10n.commonPreviousMonth,
                color: Colors.white,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  semanticLabel: l10n.commonPreviousMonth,
                ),
              ),
              Flexible(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    monthLabel,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: onNextMonth,
                tooltip: l10n.commonNextMonth,
                color: Colors.white,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  semanticLabel: l10n.commonNextMonth,
                ),
              ),
            ],
          ),
        ),
        if (onSpeakSummary != null)
          _SpeakButton(isSpeaking: isSpeaking, onPressed: onSpeakSummary!),
      ],
    );
  }

  Widget _buildBalance(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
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
                    style: const TextStyle(
                      color: SpendWiseTheme.mintOnGradient,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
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
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  height: 1.2,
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
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                height: 1.2,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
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

/// Subtle outlined circle that gives the gradient some depth.
class _DecorRing extends StatelessWidget {
  final double size;

  const _DecorRing({required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
            width: 22,
          ),
        ),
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
      style: IconButton.styleFrom(
        minimumSize: const Size.square(SpendWiseTheme.minTouchTarget),
        backgroundColor:
            isSpeaking ? Colors.white : Colors.white.withValues(alpha: 0.14),
        foregroundColor:
            isSpeaking ? SpendWiseTheme.deepEmerald : Colors.white,
      ),
      icon: Icon(
        isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded,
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
    const labelStyle = TextStyle(
      color: SpendWiseTheme.mintOnGradient,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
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
                  // White, because the gradient is lighter on this side.
                  Text(
                    percent,
                    style: SpendWiseTheme.tabular(
                      labelStyle.copyWith(color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 6,
                borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Translucent "glass" tile for the income and expense totals.
class _GlassTile extends StatelessWidget {
  final String label;
  final String amount;
  final IconData icon;
  final Color iconColor;

  const _GlassTile({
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
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            // A dark tint (not white) keeps the text contrast above 4.5:1.
            color: SpendWiseTheme.deepEmerald.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(SpendWiseTheme.controlRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.14),
              width: 0.7,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: iconColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: SpendWiseTheme.mintOnGradient,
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
