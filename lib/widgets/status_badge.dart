import 'package:flutter/material.dart';

import '../l10n/l10n_extensions.dart';
import '../theme/spendwise_theme.dart';

/// Pill that always shows icon + text + color together, so a status is still
/// clear to color-blind users and to screen readers.
class StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  /// Set to true on emerald gradients or other dark surfaces.
  final bool onDark;

  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    this.onDark = false,
  });

  factory StatusBadge.fromBudgetStatus(
    BuildContext context,
    SpendWiseStatus status, {
    String? overrideLabel,
    bool onDark = false,
  }) {
    return StatusBadge(
      label: overrideLabel ?? status.localizedLabel(context.l10n),
      icon: status.icon,
      color: onDark ? status.onDarkColor : status.color(context),
      onDark: onDark,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    final Color background;
    final Color foreground;
    if (onDark) {
      background = Colors.black.withValues(alpha: 0.20);
      foreground = Colors.white;
    } else {
      background = color.withValues(alpha: isDarkTheme ? 0.16 : 0.10);
      // Slightly darker text keeps small labels above 4.5:1 on the tint.
      foreground =
          isDarkTheme ? color : Color.lerp(color, Colors.black, 0.18)!;
    }

    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: onDark ? color : foreground),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
