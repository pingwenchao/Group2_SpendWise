import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spendwise_theme.dart';

/// Compact circular header button modeled after Apple Wallet / Wise.
/// Uses crisp white surface with soft ambient shadow in light mode (floating
/// cleanly over the sunlit mint mist) and neutral tonal fill in dark mode.
class AppleHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;
  final Color? iconColor;
  final Color? surfaceColor;

  const AppleHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
    this.iconColor,
    this.surfaceColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final fill = surfaceColor ??
        (isDark ? SpendWiseTheme.darkTonalFill : SpendWiseTheme.lightCard);
    final rawIcon = Icon(
      icon,
      size: 19,
      color: iconColor ?? scheme.onSurface,
    );

    return IconButton(
      tooltip: tooltip,
      onPressed: () {
        HapticFeedback.selectionClick();
        onPressed();
      },
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 44),
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 44),
        maximumSize: const Size(40, 44),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          boxShadow: isDark
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x0F111827),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: badgeCount > 0
            ? Badge.count(count: badgeCount, child: rawIcon)
            : rawIcon,
      ),
    );
  }
}

/// Authentic iOS Settings `30x30` rounded-square solid colored icon badge.
class AppleSettingsIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const AppleSettingsIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: Colors.white, size: size * 0.57),
    );
  }
}

/// Crisp iOS-style segmented control with tonal trough and elevated active thumb.
class AppleSegmentedControl<T> extends StatelessWidget {
  final T value;
  final List<({T value, String label})> segments;
  final ValueChanged<T>? onChanged;
  final double height;
  final Color? activeLabelColor;
  final EdgeInsetsGeometry padding;

  const AppleSegmentedControl({
    super.key,
    required this.value,
    required this.segments,
    required this.onChanged,
    this.height = 40,
    this.activeLabelColor,
    this.padding = const EdgeInsets.all(3),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final thumbColor = isDark ? const Color(0xFF2F3744) : Colors.white;

    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: SpendWiseTheme.tonalFill(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final seg in segments)
            Expanded(
              child: Semantics(
                button: true,
                selected: seg.value == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChanged == null || seg.value == value
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onChanged!(seg.value);
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: seg.value == value
                          ? thumbColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9.5),
                      boxShadow: seg.value == value && !isDark
                          ? SpendWiseTheme.thumbShadow
                          : null,
                    ),
                    child: Text(
                      seg.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: seg.value == value
                            ? FontWeight.w600
                            : FontWeight.w500,
                        letterSpacing: -0.1,
                        color: seg.value == value
                            ? (activeLabelColor ?? scheme.onSurface)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Unified SpendWise Mint Aura brand mark shared across Dashboard header,
/// Auth screen, AdaptiveShell rail, Settings About card, Splash screen,
/// and mirrored by the Android adaptive launcher icon.
class SpendWiseBrandMark extends StatelessWidget {
  final double size;
  final double? borderRadius;
  final bool showShadow;

  const SpendWiseBrandMark({
    super.key,
    this.size = 28,
    this.borderRadius,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.31);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: SpendWiseTheme.primaryGradient,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF00A86B).withValues(alpha: 0.28),
                  blurRadius: size * 0.32,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.account_balance_wallet_rounded,
        color: Colors.white,
        size: size * 0.54,
      ),
    );
  }
}

/// Signature Mint Aura primary gradient pill/rounded CTA button.
class MintGradientButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;

  const MintGradientButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.height = 50,
    this.borderRadius = SpendWiseTheme.controlRadius,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(borderRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? SpendWiseTheme.primaryGradient : null,
        color: enabled ? null : SpendWiseTheme.tonalFill(context),
        borderRadius: radius,
        boxShadow: enabled ? SpendWiseTheme.primaryCtaShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onPressed!();
                }
              : null,
          child: SizedBox(
            height: height,
            child: Center(
              child: DefaultTextStyle.merge(
                style: TextStyle(
                  color: enabled
                      ? Colors.white
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
                child: IconTheme.merge(
                  data: IconThemeData(
                    color: enabled
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
