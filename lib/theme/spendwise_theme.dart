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
            SpendWiseStatus.onTrack => const Color(0xFF00A86B),
            SpendWiseStatus.nearLimit => const Color(0xFFB45309),
            SpendWiseStatus.overBudget => const Color(0xFFE5484D),
          };
  }

  /// Bright variant for dark surfaces.
  Color get onDarkColor => switch (this) {
        SpendWiseStatus.onTrack => const Color(0xFF22C58B),
        SpendWiseStatus.nearLimit => const Color(0xFFFBBF24),
        SpendWiseStatus.overBudget => const Color(0xFFF97066),
      };
}

/// SpendWise 3.0 design tokens and Material 3 themes following the
/// **Bright Mint Aura Fintech** aesthetic:
/// - Clean airy canvas (`#F6F8FA` light / `#0E1116` soft charcoal dark)
/// - Borderless pure white cards with delicate radial mint aurora accents
/// - Sunlit mint mist atmosphere on Dashboard, Profile, and Auth screens
/// - Zero gloomy dark bricks in light mode
class SpendWiseTheme {
  SpendWiseTheme._();

  // Brand colors (fresh sunlit emerald-mint palette).
  static const Color deepEmerald = Color(0xFF065F46);
  static const Color brandTeal = Color(0xFF00A86B);
  static const Color brightEmerald = Color(0xFF22C58B);
  static const Color warmGold = Color(0xFFF59E0B);

  /// Secondary text on top of bright emerald gradients.
  static const Color mintOnGradient = Color(0xFFD1FAE5);

  /// Soft translucent mint pill fill.
  static const Color mintSoftLight = Color(0xFFE6F7F0);
  static const Color mintSoftDark = Color(0x2922C58B);

  // Neutral canvas, card, tonal fill, and hairline outline colors.
  static const Color lightCanvas = Color(0xFFF6F8FA);
  static const Color darkCanvas = Color(0xFF0E1116);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCard = Color(0xFF171C23);
  static const Color lightTonalFill = Color(0xFFEEF1F5);
  static const Color darkTonalFill = Color(0xFF232934);
  static const Color lightOutline = Color(0x10111827);
  static const Color darkOutline = Color(0x14FFFFFF);

  /// Standard horizontal page gutter matching modern fintech rhythm.
  static const double pageHorizontalPadding = 20;

  // Corner radii.
  static const double heroRadius = 24;
  static const double cardRadius = 20;
  static const double controlRadius = 14;
  static const double pillRadius = 999;

  /// Minimum touch target required by accessibility guidance.
  static const double minTouchTarget = 48;

  /// Signature fresh emerald-mint gradient for primary CTAs, progress bars,
  /// brand icon badges, and center `+` dock anchor.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00A86B), Color(0xFF10B981), Color(0xFF2DD4A3)],
    stops: [0.0, 0.58, 1.0],
  );

  /// Backward-compatible alias kept bright & fresh (no more oppressive black).
  static const LinearGradient heroGradient = primaryGradient;

  /// Warm champagne-amber accent gradient reserved for Pro / Ultra highlights.
  static const LinearGradient proBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
  );

  static const List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: Color(0x0F111827),
      blurRadius: 22,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x08111827),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> primaryCtaShadow = [
    BoxShadow(
      color: Color(0x4000A86B),
      blurRadius: 18,
      offset: Offset(0, 8),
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

  /// Neutral tonal fill for borderless search bars, inputs, and progress tracks.
  static Color tonalFill(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? darkTonalFill : lightTonalFill;
  }

  /// Soft mint tint for status pills, month capsules, and positive highlights.
  static Color mintSoft(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? mintSoftDark : mintSoftLight;
  }

  /// Soft top mint mist fading into the neutral page canvas (Dashboard/Profile).
  static BoxDecoration topMistDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF0F271F), Color(0xFF0E1518), darkCanvas]
            : const [Color(0xFFDFF5EA), Color(0xFFF1FAF6), lightCanvas],
        stops: const [0.0, 0.22, 0.44],
      ),
    );
  }

  /// Sunlit full-screen mint-to-white atmosphere for the Auth screen.
  static BoxDecoration authAtmosphereDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF0F2D23), Color(0xFF101A1D), darkCanvas]
            : const [Color(0xFFD5F3E4), Color(0xFFEEF9F4), Color(0xFFFFFFFF)],
        stops: const [0.0, 0.42, 0.78],
      ),
    );
  }

  /// Equal-width digits so money amounts line up and do not jump when changing.
  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  /// Pure tonal layering card decoration:
  /// - Light mode: crisp `#FFFFFF`, no border, soft ambient shadow.
  /// - Dark mode: `#171C23`, subtle `0.5dp` hairline border.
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

  /// Pure-white Hero balance card with subtle top-right radial mint aurora glow.
  static BoxDecoration heroAuroraDecoration(
    BuildContext context, {
    double radius = heroRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: isDark ? darkCard : lightCard,
      gradient: RadialGradient(
        center: const Alignment(0.88, -0.88),
        radius: 1.35,
        colors: isDark
            ? const [Color(0x2E22C58B), Color(0x0B10B981), Color(0x00171C23)]
            : const [Color(0x2410B981), Color(0x0C2DD4A3), Color(0x00FFFFFF)],
        stops: const [0.0, 0.42, 0.78],
      ),
      border: isDark ? Border.all(color: darkOutline, width: 0.5) : null,
      boxShadow: isDark
          ? null
          : const [
              BoxShadow(
                color: Color(0x12111827),
                blurRadius: 28,
                offset: Offset(0, 8),
              ),
              BoxShadow(
                color: Color(0x08111827),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
    );
  }

  /// Bright pure-white membership card with subtle champagne-amber aurora glow.
  static BoxDecoration proAuroraDecoration(
    BuildContext context, {
    double radius = cardRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: isDark ? darkCard : lightCard,
      gradient: RadialGradient(
        center: const Alignment(1.0, -0.9),
        radius: 1.25,
        colors: isDark
            ? const [Color(0x2AF59E0B), Color(0x00171C23)]
            : const [Color(0x1FF59E0B), Color(0x00FFFFFF)],
        stops: const [0.0, 0.65],
      ),
      border: Border.all(
        color: isDark
            ? const Color(0x47F59E0B)
            : const Color(0x38D97706),
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : const [
              BoxShadow(
                color: Color(0x1AD97706),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
            ],
    );
  }

  /// Pure-white Quick Add amount stage with delicate top-center mint glow.
  static BoxDecoration amountStageDecoration(
    BuildContext context, {
    double radius = 22,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: isDark ? darkCard : lightCard,
      gradient: RadialGradient(
        center: const Alignment(0.0, -1.0),
        radius: 1.2,
        colors: isDark
            ? const [Color(0x2822C58B), Color(0x00171C23)]
            : const [Color(0x1C10B981), Color(0x00FFFFFF)],
        stops: const [0.0, 0.72],
      ),
      border: Border.all(
        color: isDark
            ? const Color(0x4022C58B)
            : const Color(0x2E00A86B),
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : const [
              BoxShadow(
                color: Color(0x1F00A86B),
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
    );
  }

  static ThemeData light() => _build(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandTeal,
          brightness: Brightness.light,
        ).copyWith(
          primary: brandTeal,
          onPrimary: Colors.white,
          primaryContainer: mintSoftLight,
          onPrimaryContainer: const Color(0xFF007A4D),
          surface: lightCanvas,
          surfaceContainerLowest: lightCard,
          surfaceContainerLow: lightCard,
          surfaceContainer: lightTonalFill,
          surfaceContainerHigh: lightTonalFill,
          surfaceContainerHighest: lightTonalFill,
          onSurface: const Color(0xFF111827),
          onSurfaceVariant: const Color(0xFF667085),
          outlineVariant: const Color(0xFFD0D5DD),
          error: const Color(0xFFE5484D),
        ),
        scaffoldBackground: lightCanvas,
        cardColor: lightCard,
        outline: lightOutline,
        inputFill: lightTonalFill,
        snackBarColor: const Color(0xFF171C23),
      );

  static ThemeData dark() => _build(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brightEmerald,
          brightness: Brightness.dark,
        ).copyWith(
          primary: brightEmerald,
          onPrimary: const Color(0xFF03281A),
          primaryContainer: const Color(0xFF11382A),
          onPrimaryContainer: const Color(0xFF6EE7B7),
          surface: darkCanvas,
          surfaceContainerLowest: darkCanvas,
          surfaceContainerLow: darkCard,
          surfaceContainer: darkTonalFill,
          surfaceContainerHigh: darkTonalFill,
          surfaceContainerHighest: darkTonalFill,
          onSurface: const Color(0xFFF2F4F7),
          onSurfaceVariant: const Color(0xFF98A2B3),
          outlineVariant: const Color(0xFF344054),
          error: const Color(0xFFF97066),
        ),
        scaffoldBackground: darkCanvas,
        cardColor: darkCard,
        outline: darkOutline,
        inputFill: darkTonalFill,
        snackBarColor: const Color(0xFF232934),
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
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        shadowColor: const Color(0x0D111827),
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
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(minTouchTarget, 50),
          elevation: 0,
          shape: controlShape,
          textStyle: baseText.labelLarge!.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(minTouchTarget, 50),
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
            fontWeight: FontWeight.w600,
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
        height: 60,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: isSelected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return baseText.labelMedium!.copyWith(
            fontSize: 10.5,
            height: 1.1,
            overflow: TextOverflow.ellipsis,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: baseText.labelLarge!.copyWith(
          color: colorScheme.onPrimaryContainer,
          fontSize: 13,
          fontWeight: FontWeight.w600,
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
