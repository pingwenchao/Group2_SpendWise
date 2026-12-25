import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';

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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                l10n.plansActiveTier(_selectedTier.localizedName(l10n)),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _PlansBanner(),
                  const SizedBox(height: 16),
                  _BillingToggle(
                    yearly: _yearly,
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
      bottomNavigationBar: Material(
        color: theme.cardTheme.color,
        elevation: 6,
        child: SafeArea(
          minimum: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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

class _BillingToggle extends StatelessWidget {
  final bool yearly;
  final ValueChanged<bool> onChanged;

  const _BillingToggle({
    required this.yearly,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    Widget option(bool isYearly) {
      final selected = yearly == isYearly;
      final ink = selected ? colors.onPrimary : colors.onSurface;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          inMutuallyExclusiveGroup: true,
          child: Material(
            color: selected ? colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onChanged(isYearly),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Text(
                  isYearly ? l10n.proYearly : l10n.proMonthly,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(children: [option(false), option(true)]),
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
  const _PlansBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [SpendWiseTheme.deepEmerald, SpendWiseTheme.brandTeal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: SpendWiseTheme.softCardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.proHeroTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: Color(0x24FFDE88),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    color: Color(0xFFFFD572),
                    size: 28,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.plansHeroBody,
              style: const TextStyle(color: Colors.white, height: 1.4),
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

    final rows = <(String, String, String, String)>[
      (l10n.plansFeatCloudSync, '50', '∞', '∞'),
      (l10n.plansFeatCsv, '✓', '✓', '✓'),
      (l10n.plansFeatPdf, '—', '✓', '✓'),
      (l10n.plansFeatGoals, '1', '5', '∞'),
      (l10n.plansFeatRecurring, '2', '∞', '∞'),
      (l10n.plansFeatAiChat, '3/m', '30/m', '∞'),
      (l10n.plansFeatAiScan, '2/m', '15/m', '∞'),
      (l10n.plansFeatAnomalyAi, '—', '—', '✓'),
      (l10n.plansFeatAlerts, '—', '✓', '✓'),
      (l10n.plansFeatThumb, '—', '✓', '✓'),
    ];

    final colWidth =
        (MediaQuery.textScalerOf(context).scale(12) * 3.6).clamp(44.0, 58.0);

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
            buildCell(l10n.planFreeName, bold: true),
            buildCell(l10n.planProName, color: colors.primary, bold: true),
            buildCell(
              l10n.planUltraName,
              color: SpendWiseTheme.warmGold,
              bold: true,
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
