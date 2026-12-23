import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';

/// Responsive navigation shell implementing the SSW3401 Ch.3 adaptive pattern:
/// - `< 600 dp` width: bottom [NavigationBar]
/// - `>= 600 dp` width: side [NavigationRail] + subtle vertical divider
///
/// On compact-height phone landscape viewports (`height < 480 dp`), the
/// [NavigationRail] compacts vertical padding, hides the decorative leading
/// logo badge, stays non-extended, and wraps cleanly in a vertical
/// [SingleChildScrollView] so all 5 destinations remain accessible and
/// unclipped.
class AdaptiveShell extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> pages;

  const AdaptiveShell({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.pages,
  });

  static const double railBreakpoint = 600.0;
  static const double extendedRailBreakpoint = 920.0;
  static const double compactHeightBreakpoint = 480.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      (
        label: l10n.navHome,
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
      ),
      (
        label: l10n.navHistory,
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
      ),
      (
        label: l10n.navAdd,
        icon: Icons.add_circle_outline_rounded,
        selectedIcon: Icons.add_circle_rounded,
      ),
      (
        label: l10n.navBudgets,
        icon: Icons.pie_chart_outline_rounded,
        selectedIcon: Icons.pie_chart_rounded,
      ),
      (
        label: l10n.navProfile,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= railBreakpoint;
    final isCompactHeight = size.height < compactHeightBreakpoint;
    final isExtended =
        size.width >= extendedRailBreakpoint && !isCompactHeight;
    final safeIndex = pages.isEmpty
        ? 0
        : selectedIndex.clamp(0, pages.length - 1);

    final bodyStack = pages.isEmpty
        ? const SizedBox.shrink()
        : IndexedStack(index: safeIndex, children: pages);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceBg =
        isDark ? SpendWiseTheme.darkCard : SpendWiseTheme.lightCard;

    if (!isWide) {
      return Scaffold(
        body: bodyStack,
        bottomNavigationBar: Material(
          color: surfaceBg,
          child: SafeArea(
            top: false,
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.15,
              child: NavigationBar(
                selectedIndex: safeIndex.clamp(0, destinations.length - 1),
                onDestinationSelected: onDestinationSelected,
                destinations: [
                  for (final dest in destinations)
                    NavigationDestination(
                      icon: Icon(dest.icon),
                      selectedIcon: Icon(dest.selectedIcon),
                      label: dest.label,
                      tooltip: dest.label,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final railVerticalPad = isCompactHeight ? 2.0 : 6.0;

    return Scaffold(
      body: Row(
        children: [
          Material(
            color: surfaceBg,
            child: SafeArea(
              right: false,
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.85,
                maxScaleFactor: isCompactHeight ? 1.05 : 1.15,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final minHeight =
                        (constraints.maxHeight - railVerticalPad * 2)
                            .clamp(0.0, double.infinity);
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(vertical: railVerticalPad),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minHeight),
                        child: IntrinsicHeight(
                          child: NavigationRail(
                            selectedIndex:
                                safeIndex.clamp(0, destinations.length - 1),
                            onDestinationSelected: onDestinationSelected,
                            extended: isExtended,
                            groupAlignment: -1.0,
                            labelType: isExtended
                                ? NavigationRailLabelType.none
                                : NavigationRailLabelType.all,
                            backgroundColor: Colors.transparent,
                            indicatorColor: scheme.primaryContainer,
                            minWidth: isCompactHeight ? 68 : 76,
                            leading: isCompactHeight
                                ? null
                                : Padding(
                                    padding: const EdgeInsets.only(
                                      top: 12,
                                      bottom: 16,
                                    ),
                                    child: isExtended
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _BrandBadge(scheme: scheme),
                                              const SizedBox(width: 10),
                                              Text(
                                                l10n.appName,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: -0.3,
                                                    ),
                                              ),
                                            ],
                                          )
                                        : _BrandBadge(scheme: scheme),
                                  ),
                            destinations: [
                              for (final dest in destinations)
                                NavigationRailDestination(
                                  padding: EdgeInsets.symmetric(
                                    vertical: isCompactHeight ? 0 : 2,
                                  ),
                                  icon: Icon(dest.icon),
                                  selectedIcon: Icon(dest.selectedIcon),
                                  label: Text(
                                    dest.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const VerticalDivider(width: 1, thickness: 0.8),
          Expanded(
            child: SafeArea(
              left: false,
              top: false,
              bottom: false,
              child: bodyStack,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandBadge extends StatelessWidget {
  final ColorScheme scheme;

  const _BrandBadge({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.heroGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.account_balance_wallet_rounded,
        color: Colors.white,
        size: 20,
      ),
    );
  }
}
