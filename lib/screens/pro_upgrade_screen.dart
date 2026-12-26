import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';
import '../widgets/ios_components.dart';

/// Bilingual 3-tier SpendWise Plans screen (`Free` / `Pro` / `Ultra`) with a
/// monthly/yearly billing toggle, compact comparison table, and 3-way Academic
/// Demo switcher (no real payment gateway).
class ProUpgradeScreen extends StatefulWidget {
  const ProUpgradeScreen({
    super.key,
    required this.currentTier,
    required this.onChangeTier,
  });

  final PlanTier currentTier;
  final ValueChanged<PlanTier> onChangeTier;

  @override
  State<ProUpgradeScreen> createState() => _ProUpgradeScreenState();
}

class _ProUpgradeScreenState extends State<ProUpgradeScreen> {
  bool _yearly = true;
  late PlanTier _selectedTier = widget.currentTier;

  @override
  void didUpdateWidget(ProUpgradeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentTier != oldWidget.currentTier) {
      _selectedTier = widget.currentTier;
    }
  }

  void _selectTier(PlanTier tier) {
    if (tier == _selectedTier) return;
    setState(() => _selectedTier = tier);
    widget.onChangeTier(tier);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plansTitle),
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SpendWiseTheme.pageHorizontalPadding,
            8,
            SpendWiseTheme.pageHorizontalPadding,
            24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PlansBanner(
                    selectedTier: _selectedTier,
                    activeTierLabel: l10n.plansActiveTier(
                      _selectedTier.localizedName(l10n),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppleSegmentedControl<bool>(
                    value: _yearly,
                    segments: [
                      (value: false, label: l10n.proMonthly),
                      (value: true, label: l10n.proYearly),
                    ],
                    onChanged: (next) => setState(() => _yearly = next),
                  ),
                  const SizedBox(height: 12),
                  _TierPriceCards(
                    yearly: _yearly,
                    selectedTier: _selectedTier,
                    onSelectTier: _selectTier,
                  ),
                  const SizedBox(height: 16),
                  const _ComparisonTable(),
                  const SizedBox(height: 16),
                  Text(
                    l10n.plansFooter3Tier,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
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
          minimum: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: SpendWiseTheme.pageHorizontalPadding,
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.proDemoNotice,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (int i = 0; i < PlanTier.values.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _DemoTierButton(
                            tier: PlanTier.values[i],
                            selected: _selectedTier == PlanTier.values[i],
                            onTap: () => _selectTier(PlanTier.values[i]),
                          ),
                        ),
                      ],
                    ],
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

class _DemoTierButton extends StatelessWidget {
  final PlanTier tier;
  final bool selected;
  final VoidCallback onTap;

  const _DemoTierButton({
    required this.tier,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = tier.localizedName(l10n);
    if (selected) {
      return FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1),
        ),
      );
    }
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, maxLines: 1),
      ),
    );
  }
}

class _TierPriceCards extends StatelessWidget {
  final bool yearly;
  final PlanTier selectedTier;
  final ValueChanged<PlanTier> onSelectTier;

  const _TierPriceCards({
    required this.yearly,
    required this.selectedTier,
    required this.onSelectTier,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Widget card({
      required PlanTier tier,
      required String price,
      required Color accent,
    }) {
      final isCurrent = selectedTier == tier;
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onSelectTier(tier),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isCurrent
                  ? accent.withValues(alpha: 0.12)
                  : theme.cardTheme.color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCurrent ? accent : colors.outlineVariant,
                width: isCurrent ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tier.localizedName(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                    if (isCurrent) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_circle_rounded, size: 16, color: accent),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    price,
                    style: SpendWiseTheme.tabular(
                      theme.textTheme.titleMedium!.copyWith(
                        fontWeight: FontWeight.w800,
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

    return Row(
      children: [
        card(
          tier: PlanTier.pro,
          price: yearly ? l10n.plansProPriceYr : l10n.plansProPriceMo,
          accent: colors.primary,
        ),
        const SizedBox(width: 10),
        card(
          tier: PlanTier.ultra,
          price: yearly ? l10n.plansUltraPriceYr : l10n.plansUltraPriceMo,
          accent: SpendWiseTheme.warmGold,
        ),
      ],
    );
  }
}

class _PlansBanner extends StatelessWidget {
  final PlanTier selectedTier;
  final String activeTierLabel;

  const _PlansBanner({
    required this.selectedTier,
    required this.activeTierLabel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isUltra = selectedTier == PlanTier.ultra;
    final accentFg = isUltra
        ? (isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309))
        : scheme.primary;
    final accentBg = isUltra
        ? (isDark ? const Color(0x2EF59E0B) : const Color(0xFFFFF5E5))
        : SpendWiseTheme.mintSoft(context);

    return DecoratedBox(
      decoration: isUltra
          ? SpendWiseTheme.proAuroraDecoration(
              context,
              radius: SpendWiseTheme.heroRadius,
            )
          : SpendWiseTheme.heroAuroraDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accentBg,
                          borderRadius: BorderRadius.circular(
                            SpendWiseTheme.pillRadius,
                          ),
                        ),
                        child: Text(
                          activeTierLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accentFg,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.proHeroTitle,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 21,
                          height: 1.18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    color: accentFg,
                    size: 26,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.plansHeroBody,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unlimitedCalls = l10n.quotaUnlimitedCalls;

    final rows = <(String, String, String, String)>[
      (
        l10n.plansFeatCloudSync,
        l10n.plansRecordsCount(50),
        l10n.plansUnlimitedRecords,
        l10n.plansUnlimitedRecords,
      ),
      (l10n.plansFeatCsv, '✓', '✓', '✓'),
      (l10n.plansFeatPdf, '—', '✓', '✓'),
      (
        l10n.plansFeatGoals,
        l10n.plansGoalsCount(1),
        l10n.plansGoalsCount(5),
        l10n.plansUnlimitedGoals,
      ),
      (
        l10n.plansFeatRecurring,
        l10n.plansRulesCount(2),
        l10n.plansUnlimitedRules,
        l10n.plansUnlimitedRules,
      ),
      (
        l10n.plansFeatAiChat,
        l10n.plansPerMonthShort(3),
        l10n.plansPerMonthShort(30),
        unlimitedCalls,
      ),
      (
        l10n.plansFeatAiScan,
        l10n.plansPerMonthShort(2),
        l10n.plansPerMonthShort(15),
        unlimitedCalls,
      ),
      (l10n.plansFeatAnomalyAi, '—', '—', '✓'),
      (l10n.plansFeatAlerts, '—', '✓', '✓'),
      (l10n.plansFeatThumb, '—', '✓', '✓'),
    ];

    final colWidth =
        (MediaQuery.textScalerOf(context).scale(12) * 4.6).clamp(56.0, 76.0);

    Widget buildCell(String text, {Color? color, bool bold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    Widget buildTierHeader(
      String title, {
      String? badge,
      Color? color,
      Color? badgeBg,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    badge,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget buildRow(
      Widget label,
      Widget free,
      Widget pro,
      Widget ultra,
    ) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                child: Align(alignment: Alignment.centerLeft, child: label),
              ),
            ),
            SizedBox(width: colWidth, child: free),
            Container(
              width: colWidth,
              color: colors.primary.withValues(alpha: 0.08),
              child: pro,
            ),
            Container(
              width: colWidth,
              color: SpendWiseTheme.warmGold.withValues(alpha: 0.12),
              child: ultra,
            ),
          ],
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          buildRow(
            Text(
              l10n.proCompareTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            buildTierHeader(l10n.planFreeName),
            buildTierHeader(
              l10n.planProName,
              badge: l10n.plansBadgeRecommended,
              color: colors.primary,
              badgeBg: colors.primary.withValues(alpha: 0.16),
            ),
            buildTierHeader(
              l10n.planUltraName,
              badge: l10n.plansBadgeAllIn,
              color: SpendWiseTheme.warmGold,
              badgeBg: SpendWiseTheme.warmGold.withValues(alpha: 0.18),
            ),
          ),
          for (final (label, free, pro, ultra) in rows) ...[
            Divider(height: 1, color: colors.outlineVariant),
            buildRow(
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              buildCell(
                free,
                color: free == '—'
                    ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                    : colors.onSurface,
              ),
              buildCell(
                pro,
                color: pro == '—'
                    ? colors.onSurfaceVariant.withValues(alpha: 0.5)
                    : colors.primary,
                bold: true,
              ),
              buildCell(
                ultra,
                color: SpendWiseTheme.warmGold,
                bold: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
