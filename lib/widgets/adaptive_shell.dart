import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';

/// Responsive navigation shell implementing the SSW3401 Ch.3 adaptive pattern:
/// - `< 600 dp` width: bottom [NavigationBar]
/// - `>= 600 dp` width: side [NavigationRail] + subtle vertical divider
///
/// Uses [IndexedStack] so scroll positions and active screen state persist
/// smoothly across tab switches.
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

    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= railBreakpoint;
    final isExtended = width >= extendedRailBreakpoint;
    final safeIndex = pages.isEmpty
        ? 0
        : selectedIndex.clamp(0, pages.length - 1);

    final bodyStack = pages.isEmpty
        ? const SizedBox.shrink()
        : IndexedStack(index: safeIndex, children: pages);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isWide) {
      return Scaffold(
        body: bodyStack,
        bottomNavigationBar: Material(
          color: isDark ? SpendWiseTheme.darkCard : SpendWiseTheme.lightCard,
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

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: safeIndex.clamp(0, destinations.length - 1),
              onDestinationSelected: onDestinationSelected,
              extended: isExtended,
              labelType: isExtended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              backgroundColor:
                  isDark ? SpendWiseTheme.darkCard : SpendWiseTheme.lightCard,
              indicatorColor: scheme.primaryContainer,
              minWidth: 76,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 16),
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
                                  fontWeight: FontWeight.w800,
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
                    icon: Icon(dest.icon),
                    selectedIcon: Icon(dest.selectedIcon),
                    label: Text(dest.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1, thickness: 0.8),
            Expanded(child: bodyStack),
          ],
        ),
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
