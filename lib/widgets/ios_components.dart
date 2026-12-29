import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/spendwise_theme.dart';

/// Compact circular header button modeled after Apple Wallet / Wise.
/// Uses crisp white surface with soft ambient shadow in light mode (floating
/// cleanly over the sunlit mint mist) and neutral tonal fill in dark mode.
class AppleHeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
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
    final isEnabled = onPressed != null;
    final resolvedIconColor = iconColor ?? scheme.onSurface;
    final rawIcon = Icon(
      icon,
      size: 19,
      color: isEnabled
          ? resolvedIconColor
          : resolvedIconColor.withValues(alpha: 0.4),
    );

    return IconButton(
      tooltip: tooltip,
      onPressed: isEnabled
          ? () {
              HapticFeedback.selectionClick();
              onPressed!();
            }
          : null,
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

/// Unified SpendWise Option A brand mark (Apple Wallet layered emerald wallet)
/// shared across Dashboard header, Auth screen, AdaptiveShell rail, Settings
/// About card, Splash screen, and mirrored 1:1 by the Android adaptive icon.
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
    final radius = borderRadius ?? (size * 0.28);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF044E3B).withValues(alpha: 0.28),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          size: Size.square(size),
          painter: const _SpendWiseBrandMarkPainter(),
        ),
      ),
    );
  }
}

class _SpendWiseBrandMarkPainter extends CustomPainter {
  const _SpendWiseBrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 108.0;
    canvas.save();
    canvas.scale(scale, scale);

    const bounds = Rect.fromLTWH(0, 0, 108, 108);

    // 1. Velvet emerald linear gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF044E3B), Color(0xFF059669), Color(0xFF10B981)],
        stops: [0.0, 0.52, 1.0],
      ).createShader(bounds);
    canvas.drawRect(bounds, bgPaint);

    // 2. Soft top-left mint radial glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.56, -0.72),
        radius: 1.44,
        colors: [
          const Color(0xFF6EE7B7).withValues(alpha: 0.34),
          const Color(0xFF059669).withValues(alpha: 0.0),
        ],
      ).createShader(bounds);
    canvas.drawRect(bounds, glowPaint);

    // 3. Soft wallet drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(25, 40, 56, 41),
        const Radius.circular(11),
      ),
      Paint()..color = const Color(0xFF022C22).withValues(alpha: 0.28),
    );

    // 4. Back tilted mint card (-7 deg around 50, 38)
    canvas.save();
    canvas.translate(50, 38);
    canvas.rotate(-7 * 3.141592653589793 / 180.0);
    canvas.translate(-50, -38);
    const mintRect = Rect.fromLTWH(30, 25, 42, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(mintRect, const Radius.circular(5.5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD1FAE5), Color(0xFF6EE7B7)],
        ).createShader(const Rect.fromLTRB(28, 20, 68, 40)),
    );
    canvas.restore();

    // 5. Front peeking champagne-gold card (+4 deg around 56, 38)
    canvas.save();
    canvas.translate(56, 38);
    canvas.rotate(4 * 3.141592653589793 / 180.0);
    canvas.translate(-56, -38);
    const goldRect = Rect.fromLTWH(35, 29, 40, 22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(goldRect, const Radius.circular(5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
        ).createShader(const Rect.fromLTRB(34, 24, 78, 44)),
    );
    canvas.restore();

    // 6. Sculpted pure white wallet body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(25, 37, 56, 41),
        const Radius.circular(11),
      ),
      Paint()..color = Colors.white,
    );

    // 7. Subtle top-lip highlight
    final lipPath = Path()
      ..moveTo(36, 37)
      ..lineTo(70, 37)
      ..cubicTo(75, 37, 79, 40.5, 80.5, 45)
      ..lineTo(25.5, 45)
      ..cubicTo(27, 40.5, 31, 37, 36, 37)
      ..close();
    canvas.drawPath(lipPath, Paint()..color = const Color(0xFFECFDF5));

    // 8. Sculpted emerald clasp pocket
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(59, 50, 25, 15),
        const Radius.circular(7.5),
      ),
      Paint()..color = const Color(0xFF059669),
    );

    // 9. Gold clasp button + specular dot
    canvas.drawCircle(
      const Offset(66.5, 57.5),
      4.0,
      Paint()..color = const Color(0xFFFBBF24),
    );
    canvas.drawCircle(
      const Offset(66.5, 57.5),
      1.4,
      Paint()..color = const Color(0xFFFEF3C7),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpendWiseBrandMarkPainter oldDelegate) => false;
}

/// Signature Mint Aura primary gradient pill/rounded CTA button.
class MintGradientButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double minWidth;

  const MintGradientButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.height = 50,
    this.borderRadius = SpendWiseTheme.controlRadius,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.minWidth = 64,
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
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minWidth, minHeight: height),
            child: SizedBox(
              height: height,
              child: Padding(
                padding: padding,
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
        ),
      ),
    );
  }
}
