import 'package:flutter/material.dart';

/// Semantic budget status pairing text label, icon, and color
/// so status information never relies on color alone (accessibility).
enum SpendWiseStatus {
  onTrack,
  nearLimit,
  overBudget;

  String get label => switch (this) {
        SpendWiseStatus.onTrack => 'On Track',
        SpendWiseStatus.nearLimit => 'Near Limit',
        SpendWiseStatus.overBudget => 'Over Budget',
      };

  IconData get icon => switch (this) {
        SpendWiseStatus.onTrack => Icons.check_circle_rounded,
        SpendWiseStatus.nearLimit => Icons.warning_amber_rounded,
        SpendWiseStatus.overBudget => Icons.error_rounded,
      };

  Color color(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? onDarkColor
        : switch (this) {
            SpendWiseStatus.onTrack => const Color(0xFF047857),
            SpendWiseStatus.nearLimit => const Color(0xFFB45309),
            SpendWiseStatus.overBudget => const Color(0xFFBE123C),
          };
  }

  /// Bright variant for dark surfaces, including the emerald Hero gradient
  /// (which stays dark even while the app is in light mode).
  Color get onDarkColor => switch (this) {
        SpendWiseStatus.onTrack => const Color(0xFF34D399),
        SpendWiseStatus.nearLimit => const Color(0xFFFBBF24),
        SpendWiseStatus.overBudget => const Color(0xFFF87171),
      };
}

/// SpendWise design tokens and Material 3 themes (emerald Fintech style).
///
/// Screens should read colors, radii, shadows, and gradients from here instead
/// of hard-coding them, so Light and Dark mode always stay consistent.
class SpendWiseTheme {
  SpendWiseTheme._();

  // Brand colors.
  static const Color deepEmerald = Color(0xFF064E3B);
  static const Color brandTeal = Color(0xFF0F766E);
  static const Color brightEmerald = Color(0xFF10B981);
  static const Color warmGold = Color(0xFFF59E0B);

  /// Secondary text on top of the emerald gradients.
  static const Color mintOnGradient = Color(0xFFD1FAE5);

  // Canvas, card, and hairline outline colors.
  static const Color lightCanvas = Color(0xFFF5F7F6);
  static const Color darkCanvas = Color(0xFF0A1110);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCard = Color(0xFF131D1B);
  static const Color lightOutline = Color(0xFFE7ECEB);
  static const Color darkOutline = Color(0xFF22312E);

  // Corner radii.
  static const double heroRadius = 24;
  static const double cardRadius = 20;
  static const double controlRadius = 16;
  static const double pillRadius = 999;

  /// Minimum touch target required by Material accessibility guidance.
  static const double minTouchTarget = 48;

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepEmerald, brandTeal, Color(0xFF0D9488)],
    // The lightest teal only appears near the corner, which keeps white text
    // readable across the rest of the card.
    stops: [0, 0.68, 1],
  );

  /// Deep emerald fading into dark gold, reserved for SpendWise Pro surfaces.
  static const LinearGradient proBannerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [deepEmerald, Color(0xFF1F4D33), Color(0xFF6B4A12)],
    stops: [0, 0.55, 1],
  );

  static const List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: Color(0x0D0F172A),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  /// Equal-width digits so RM amounts line up and do not jump when they change.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Shared card look: soft shadow in light mode, hairline outline in both.
  static BoxDecoration elevatedCard(
    BuildContext context, {
    double radius = cardRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? darkCard : lightCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDark ? darkOutline : lightOutline,
        width: isDark ? 0.7 : 0.6,
      ),
      boxShadow: isDark ? null : softCardShadow,
    );
  }

  static ThemeData light() => _build(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandTeal,
          brightness: Brightness.light,
        ).copyWith(
          primary: brandTeal,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFD1FAE5),
          onPrimaryContainer: deepEmerald,
          surface: lightCanvas,
        ),
        scaffoldBackground: lightCanvas,
        cardColor: lightCard,
        outline: lightOutline,
        outlineWidth: 0.6,
        inputFill: const Color(0xFFEEF2F1),
        snackBarColor: const Color(0xFF12312A),
      );

  static ThemeData dark() => _build(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brightEmerald,
          brightness: Brightness.dark,
        ).copyWith(
          primary: brightEmerald,
          onPrimary: const Color(0xFF022C22),
          primaryContainer: const Color(0xFF134237),
          onPrimaryContainer: const Color(0xFFA7F3D0),
          surface: darkCanvas,
        ),
        scaffoldBackground: darkCanvas,
        cardColor: darkCard,
        outline: darkOutline,
        outlineWidth: 0.7,
        inputFill: const Color(0xFF1A2624),
        snackBarColor: const Color(0xFF22312E),
      );

  static ThemeData _build({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color outline,
    required double outlineWidth,
    required Color inputFill,
    required Color snackBarColor,
  }) {
    final isDark = colorScheme.brightness == Brightness.dark;
    // Component styles replace the default text style instead of merging with
    // it, so they start from the base text theme to keep its font family.
    final baseText = ThemeData(colorScheme: colorScheme).textTheme;
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(controlRadius),
    );

    OutlineInputBorder inputBorder(BorderSide side) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: side,
        );
    final inputHairline = inputBorder(
      BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: baseText.titleLarge!.copyWith(
          color: colorScheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: isDark ? 0 : 0.6,
        shadowColor: const Color(0x140F172A),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: outline, width: outlineWidth),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: inputHairline,
        enabledBorder: inputHairline,
        disabledBorder: inputHairline,
        focusedBorder: inputBorder(
          BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: inputBorder(BorderSide(color: colorScheme.error)),
        focusedErrorBorder: inputBorder(
          BorderSide(color: colorScheme.error, width: 1.5),
        ),
        errorMaxLines: 2,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(minTouchTarget, 50),
          shape: controlShape,
          textStyle: baseText.labelLarge!.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(minTouchTarget, 50),
          shape: controlShape,
          side: BorderSide(
            color: colorScheme.outline.withValues(alpha: 0.45),
          ),
          textStyle: baseText.labelLarge!.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          shape: controlShape,
          textStyle: baseText.labelLarge!.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 80,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return baseText.labelMedium!.copyWith(
            fontSize: 12,
            height: 1.15,
            overflow: TextOverflow.ellipsis,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: snackBarColor,
        contentTextStyle: baseText.bodyMedium!.copyWith(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFF6EE7B7),
        elevation: 2,
        shape: controlShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: colorScheme.primaryContainer,
        checkmarkColor: colorScheme.onPrimaryContainer,
        labelStyle: baseText.labelLarge!.copyWith(
          color: colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: outline, width: outlineWidth),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        modalBackgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outline,
        thickness: 0.8,
        space: 1,
      ),
    );
  }
}
