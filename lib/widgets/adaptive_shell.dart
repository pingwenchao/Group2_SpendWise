import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final surfaceBg =
        isDark ? SpendWiseTheme.darkCard : SpendWiseTheme.lightCard;
    final hairline =
        isDark ? SpendWiseTheme.darkOutline : SpendWiseTheme.lightOutline;

    void handleSelect(int index) {
      if (index != safeIndex) {
        HapticFeedback.selectionClick();
      }
      onDestinationSelected(index);
    }

    if (!isWide) {
      return Scaffold(
        body: bodyStack,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: surfaceBg,
            border: Border(top: BorderSide(color: hairline, width: 0.5)),
          ),
          child: Material(
            color: Colors.transparent,
            child: SafeArea(
              top: false,
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.15,
                child: NavigationBar(
                  selectedIndex: safeIndex.clamp(0, destinations.length - 1),
                  onDestinationSelected: handleSelect,
                  destinations: [
                    for (int i = 0; i < destinations.length; i++)
                      if (i == 2)
                        NavigationDestination(
                          icon: _CenterAddIcon(
                            selected: false,
                            color: scheme.primary,
                            onColor: scheme.onPrimary,
                          ),
                          selectedIcon: _CenterAddIcon(
                            selected: true,
                            color: scheme.primary,
                            onColor: scheme.onPrimary,
                          ),
                          label: destinations[i].label,
                          tooltip: destinations[i].label,
                        )
                      else
                        NavigationDestination(
                          icon: Icon(destinations[i].icon),
                          selectedIcon: Icon(destinations[i].selectedIcon),
                          label: destinations[i].label,
                          tooltip: destinations[i].label,
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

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
                            onDestinationSelected: handleSelect,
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
          VerticalDivider(width: 0.5, thickness: 0.5, color: hairline),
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

class _CenterAddIcon extends StatelessWidget {
  final bool selected;
  final Color color;
  final Color onColor;

  const _CenterAddIcon({
    required this.selected,
    required this.color,
    required this.onColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: selected
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.add_rounded, color: onColor, size: 20),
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
