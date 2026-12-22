import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../theme/spendwise_theme.dart';

class ProUpgradeScreen extends StatefulWidget {
  const ProUpgradeScreen({
    super.key,
    required this.isPro,
    required this.onChangeTier,
  });

  final bool isPro;
  final ValueChanged<PlanTier> onChangeTier;

  @override
  State<ProUpgradeScreen> createState() => _ProUpgradeScreenState();
}

class _ProUpgradeScreenState extends State<ProUpgradeScreen> {
  bool _yearly = true;
  late bool _isPro = widget.isPro;

  @override
  void didUpdateWidget(ProUpgradeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPro != oldWidget.isPro) _isPro = widget.isPro;
  }

  void _switchTier() {
    setState(() => _isPro = !_isPro);
    widget.onChangeTier(_isPro ? PlanTier.pro : PlanTier.free);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('SpendWise Pro'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(
              _isPro ? 'Pro plan' : 'Free plan',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.primary,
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
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ProBanner(),
                  const SizedBox(height: 16),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                      side: BorderSide(color: colors.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [_option(false), _option(true)],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _yearly
                        ? 'RM 4.16/mo equivalent · Save RM 20.90 a year'
                        : 'RM 5.90 each month · RM 70.80 over 12 months',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _Comparison(),
                  const SizedBox(height: 16),
                  Text(
                    'Priced for Malaysian students — less than one campus drink per month, zero ads, no bank login required.',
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
            child: SizedBox(
              width: 640,
              child: FilledButton(
                onPressed: _switchTier,
                child: Text(
                  _isPro ? 'Switch Back to Free (Demo)' : 'Activate Pro (Demo)',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _option(bool yearly) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = yearly == _yearly;
    final ink = selected ? colors.onPrimary : colors.onSurface;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? colors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _yearly = yearly),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    yearly ? 'Yearly · Save 30%' : 'Monthly',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(color: ink),
                  ),
                  Text(
                    yearly ? 'RM 49.90/yr' : 'RM 5.90/mo',
                    textAlign: TextAlign.center,
                    style: SpendWiseTheme.tabular(
                      theme.textTheme.titleMedium!.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w800,
                      ),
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

class _ProBanner extends StatelessWidget {
  const _ProBanner();

  @override
  Widget build(BuildContext context) {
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
      child: const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Stay ahead of your budget',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0x24FFDE88),
                  child: CustomPaint(size: Size.square(36), painter: _Crown()),
                ),
              ],
            ),
            SizedBox(height: 10),
            Text(
              'Get an alert at 80% and 100%, back up your records and share reports for club claims.',
              style: TextStyle(color: Colors.white, height: 1.4),
            ),
            Divider(color: Colors.white30, height: 26),
            Text(
              'Academic Demo Mode — In-App Switch (No Real Payment)',
              style: TextStyle(
                color: Color(0xFFFFE3A1),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Crown extends CustomPainter {
  const _Crown();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()..color = const Color(0xFFFFD572);
    canvas.drawPath(
      Path()
        ..moveTo(3, 10)
        ..lineTo(11, 16)
        ..lineTo(18, 5)
        ..lineTo(25, 16)
        ..lineTo(33, 10)
        ..lineTo(29, 25)
        ..lineTo(7, 25)
        ..close(),
      gold,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(7, 27, 29, 30, const Radius.circular(2)),
      gold,
    );
    for (final point in const [Offset(3, 10), Offset(18, 5), Offset(33, 10)]) {
      canvas.drawCircle(point, 2, gold);
    }
  }

  @override
  bool shouldRepaint(_Crown oldDelegate) => false;
}

class _Comparison extends StatelessWidget {
  const _Comparison();

  static const _features = [
    ('5 Core Functions & Offline SQLite', true),
    ('Camera Receipt Capture & Compression', true),
    ('Basic Monthly Charts & Summaries', true),
    ('Firebase Cloud Backup & Multi-Device Sync', false),
    ('Optional Compact Cloud Receipt Thumbnails (<150 KB)', false),
    ('Instant 80% / 100% Budget-Limit Alerts', false),
    ('One-Tap Monthly PDF & CSV Report Export', false),
    ('Custom Savings Goals & Top-Ups', false),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final column = (MediaQuery.textScalerOf(context).scale(14) * 4).clamp(
      56.0,
      80.0,
    );
    Widget row(Widget label, Widget free, Widget pro) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
              child: Align(alignment: Alignment.centerLeft, child: label),
            ),
          ),
          SizedBox(
            width: column,
            child: Center(child: free),
          ),
          Container(
            width: column,
            color: colors.primary.withValues(alpha: 0.08),
            alignment: Alignment.center,
            child: pro,
          ),
        ],
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          DefaultTextStyle(
            style: theme.textTheme.titleSmall!.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
            child: row(
              const Text('Compare plans'),
              const Text('Free\nRM 0'),
              Text('Pro', style: TextStyle(color: colors.primary)),
            ),
          ),
          for (final (label, free) in _features) ...[
            Divider(height: 1, color: colors.outlineVariant),
            Semantics(
              excludeSemantics: true,
              label:
                  '$label. ${free ? "Included in Free and Pro" : "Pro only"}.',
              child: row(
                Text(label, style: theme.textTheme.bodyMedium),
                Icon(
                  free ? Icons.check_rounded : Icons.lock_outline_rounded,
                  size: free ? 22 : 17,
                  color: colors.onSurfaceVariant,
                ),
                Icon(
                  Icons.check_circle_rounded,
                  size: 21,
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
