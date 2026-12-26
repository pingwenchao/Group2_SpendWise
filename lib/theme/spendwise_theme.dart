import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
            SpendWiseStatus.onTrack => const Color(0xFF0A7D5A),
            SpendWiseStatus.nearLimit => const Color(0xFFB45309),
            SpendWiseStatus.overBudget => const Color(0xFFD92D20),
          };
  }

  /// Bright variant for dark surfaces, including the obsidian-emerald Hero card
  /// (which stays dark even while the app is in light mode).
  Color get onDarkColor => switch (this) {
        SpendWiseStatus.onTrack => const Color(0xFF34D399),
        SpendWiseStatus.nearLimit => const Color(0xFFFBBF24),
        SpendWiseStatus.overBudget => const Color(0xFFF87171),
      };
}

/// SpendWise design tokens and Material 3 themes following the
/// **Apple Wallet × Wise Minimalist Fintech** aesthetic:
/// - Pure neutral iOS grouped canvas (`#F2F2F7` light / `#000000` OLED dark)
/// - Borderless pure white cards with whisper-subtle ambient shadow in light mode
/// - Elevated `#1C1C1E` surfaces with 0.5dp hairlines in dark mode
/// - Restraint with brand emerald accent (primary CTAs, active nav, positive deltas)
class SpendWiseTheme {
  SpendWiseTheme._();

  // Brand colors.
  static const Color deepEmerald = Color(0xFF0A2E26);
  static const Color brandTeal = Color(0xFF0D7A5F);
  static const Color brightEmerald = Color(0xFF10B981);
  static const Color warmGold = Color(0xFFFF9500);

  /// Secondary text on top of dark emerald/obsidian gradients.
  static const Color mintOnGradient = Color(0xFFA7F3D0);

  // Pure neutral iOS canvas, card, tonal fill, and hairline outline colors.
  static const Color lightCanvas = Color(0xFFF2F2F7);
  static const Color darkCanvas = Color(0xFF000000);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCard = Color(0xFF1C1C1E);
  static const Color lightTonalFill = Color(0xFFE8E8ED);
  static const Color darkTonalFill = Color(0xFF2C2C2E);
  static const Color lightOutline = Color(0x14000000);
  static const Color darkOutline = Color(0x1FFFFFFF);

  /// Standard horizontal page gutter matching Apple Wallet / Wise rhythm.
  static const double pageHorizontalPadding = 20;

  // Corner radii.
  static const double heroRadius = 26;
  static const double cardRadius = 20;
  static const double controlRadius = 14;
  static const double pillRadius = 999;

  /// Minimum touch target required by accessibility guidance.
  static const double minTouchTarget = 48;

  /// Apple Card / Wise obsidian-to-emerald Hero wallet gradient.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A1114), Color(0xFF0D2621), Color(0xFF0F4035)],
    stops: [0.0, 0.58, 1.0],
  );

  /// Obsidian fading into warm bronze-gold, reserved for Pro / Ultra surfaces.
  static const LinearGradient proBannerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF111317), Color(0xFF1D2422), Color(0xFF4A3716)],
    stops: [0.0, 0.6, 1.0],
  );

  static const List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 20,
      offset: Offset(0, 4),
    ),
  ];

  /// Subtle elevated thumb shadow for iOS-style segmented controls.
  static const List<BoxShadow> thumbShadow = [
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  /// Neutral tonal fill for borderless search bars, circular header actions,
  /// progress tracks, and segmented control troughs.
  static Color tonalFill(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? darkTonalFill : lightTonalFill;
  }

  /// Equal-width digits so money amounts line up and do not jump when changing.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Pure tonal layering card decoration:
  /// - Light mode: crisp `#FFFFFF`, no outline border, soft ambient shadow.
  /// - Dark mode: `#1C1C1E`, subtle `0.5dp` hairline border, no shadow.
  static BoxDecoration elevatedCard(
    BuildContext context, {
    double radius = cardRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? darkCard : lightCard,
      borderRadius: BorderRadius.circular(radius),
      border: isDark ? Border.all(color: darkOutline, width: 0.5) : null,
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
          primaryContainer: const Color(0xFFD6F1E8),
          onPrimaryContainer: const Color(0xFF064E3B),
          surface: lightCanvas,
          surfaceContainerLowest: lightCard,
          surfaceContainerLow: lightCard,
          surfaceContainer: lightTonalFill,
          surfaceContainerHigh: lightTonalFill,
          surfaceContainerHighest: lightTonalFill,
          onSurface: const Color(0xFF111827),
          onSurfaceVariant: const Color(0xFF6B7280),
          outlineVariant: const Color(0xFFD1D1D6),
        ),
        scaffoldBackground: lightCanvas,
        cardColor: lightCard,
        outline: lightOutline,
        inputFill: lightTonalFill,
        snackBarColor: const Color(0xFF1C1C1E),
      );

  static ThemeData dark() => _build(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brightEmerald,
          brightness: Brightness.dark,
        ).copyWith(
          primary: brightEmerald,
          onPrimary: const Color(0xFF022C22),
          primaryContainer: const Color(0xFF103A2D),
          onPrimaryContainer: const Color(0xFFA7F3D0),
          surface: darkCanvas,
          surfaceContainerLowest: darkCanvas,
          surfaceContainerLow: darkCard,
          surfaceContainer: darkTonalFill,
          surfaceContainerHigh: darkTonalFill,
          surfaceContainerHighest: darkTonalFill,
          onSurface: const Color(0xFFF5F5F7),
          onSurfaceVariant: const Color(0xFF98989D),
          outlineVariant: const Color(0xFF3A3A3C),
        ),
        scaffoldBackground: darkCanvas,
        cardColor: darkCard,
        outline: darkOutline,
        inputFill: darkTonalFill,
        snackBarColor: const Color(0xFF2C2C2E),
      );

  static ThemeData _build({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color outline,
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
    final borderlessInput = inputBorder(BorderSide.none);

    final overlayStyle = (isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: cardColor,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleSpacing: pageHorizontalPadding,
        toolbarHeight: 56,
        systemOverlayStyle: overlayStyle,
        titleTextStyle: baseText.titleLarge!.copyWith(
          color: colorScheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shadowColor: const Color(0x0A000000),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: isDark
              ? BorderSide(color: outline, width: 0.5)
              : BorderSide.none,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: borderlessInput,
        enabledBorder: borderlessInput,
        disabledBorder: borderlessInput,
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
          minimumSize: const Size(minTouchTarget, 52),
          elevation: 0,
          shape: controlShape,
          textStyle: baseText.labelLarge!.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(minTouchTarget, 52),
          shape: controlShape,
          side: BorderSide(color: outline, width: 1),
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
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 64,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: isSelected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return baseText.labelMedium!.copyWith(
            fontSize: 11,
            height: 1.1,
            overflow: TextOverflow.ellipsis,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? colorScheme.primary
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
        backgroundColor: inputFill,
        selectedColor: colorScheme.primaryContainer,
        checkmarkColor: colorScheme.onPrimaryContainer,
        labelStyle: baseText.labelLarge!.copyWith(
          color: colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: baseText.labelLarge!.copyWith(
          color: colorScheme.onPrimaryContainer,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        modalBackgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
        thickness: 0.5,
        space: 1,
      ),
    );
  }
}
