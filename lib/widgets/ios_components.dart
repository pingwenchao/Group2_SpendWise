import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spendwise_theme.dart';

/// Compact circular tonal header button modeled after Apple Wallet / Wise.
/// Renders a crisp `36x36` circular surface inside a `40x44` hit box so up to
/// 3 header actions fit comfortably on narrow 360dp phones without clipping.
class AppleHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;
  final Color? iconColor;

  const AppleHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fill = SpendWiseTheme.tonalFill(context);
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
    this.height = 42,
    this.activeLabelColor,
    this.padding = const EdgeInsets.all(3),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final thumbColor = isDark ? const Color(0xFF3A3A3C) : Colors.white;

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
                        fontSize: 13.5,
                        fontWeight: seg.value == value
                            ? FontWeight.w700
                            : FontWeight.w600,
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
