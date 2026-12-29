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
            SpendWiseStatus.onTrack => const Color(0xFF1F7A63),
            SpendWiseStatus.nearLimit => const Color(0xFFB45309),
            SpendWiseStatus.overBudget => const Color(0xFFE5484D),
          };
  }

  /// Bright variant for dark surfaces.
  Color get onDarkColor => switch (this) {
        SpendWiseStatus.onTrack => const Color(0xFF4FB89A),
        SpendWiseStatus.nearLimit => const Color(0xFFFBBF24),
        SpendWiseStatus.overBudget => const Color(0xFFF97066),
      };
}

/// SpendWise 4.0 design tokens and Material 3 themes following the
/// **Jade Mist (青玉晨雾)** aesthetic:
/// - Clean airy mist canvas (`#F7F9F8` light / `#0E1116` soft charcoal dark)
/// - Low-saturation refined jade primary (`#1F7A63` light / `#4FB89A` dark)
/// - Borderless pure white cards with delicate radial jade aurora accents
/// - Fresh morning mist atmosphere on Dashboard, Profile, and Auth screens
/// - Soft desaturated champagne gold (`#B88228`) for Pro / Ultra highlights
class SpendWiseTheme {
  SpendWiseTheme._();

  // Brand colors (Jade Mist / 青玉晨雾 low-saturation emerald palette).
  static const Color deepEmerald = Color(0xFF134E3F);
  static const Color brandTeal = Color(0xFF1F7A63);
  static const Color brightEmerald = Color(0xFF4FB89A);
  static const Color warmGold = Color(0xFFB88228);

  /// Secondary text on top of jade gradients.
  static const Color mintOnGradient = Color(0xFFD6EFE6);

  /// Soft translucent jade pill fill.
  static const Color mintSoftLight = Color(0xFFE5F3ED);
  static const Color mintSoftDark = Color(0x294FB89A);

  // Neutral canvas, card, tonal fill, and hairline outline colors.
  static const Color lightCanvas = Color(0xFFF7F9F8);
  static const Color darkCanvas = Color(0xFF0E1116);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCard = Color(0xFF171C23);
  static const Color lightTonalFill = Color(0xFFEDF1EF);
  static const Color darkTonalFill = Color(0xFF232934);
  static const Color lightOutline = Color(0x1013221D);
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
    colors: [Color(0xFF1B6B57), Color(0xFF2D8E74), Color(0xFF53B398)],
    stops: [0.0, 0.56, 1.0],
  );

  /// Backward-compatible alias kept bright & fresh (no more oppressive black).
  static const LinearGradient heroGradient = primaryGradient;

  /// Soft champagne-gold accent gradient reserved for Pro / Ultra highlights.
  static const LinearGradient proBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC89438), Color(0xFFA9741F)],
  );

  static const List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: Color(0x0D13221D),
      blurRadius: 22,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0713221D),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> primaryCtaShadow = [
    BoxShadow(
      color: Color(0x331F7A63),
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

  /// Soft top jade mist fading into the neutral page canvas (Dashboard/Profile).
  static BoxDecoration topMistDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF10241E), Color(0xFF0E1617), darkCanvas]
            : const [Color(0xFFE4F2EC), Color(0xFFF2F8F5), lightCanvas],
        stops: const [0.0, 0.44, 1.0],
      ),
    );
  }

  /// Fresh jade-mist-to-white atmosphere for the Auth screen.
  static BoxDecoration authAtmosphereDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF112922), Color(0xFF0E1816), darkCanvas]
            : const [Color(0xFFDCEEE6), Color(0xFFEFF7F3), Color(0xFFFFFFFF)],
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

  /// Pure-white Hero balance card with subtle top-right radial jade aurora glow.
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
            ? [
                const Color(0xFF4FB89A).withValues(alpha: 0.22),
                const Color(0xFF161D1C),
                darkCard,
              ]
            : [
                const Color(0xFF2D8E74).withValues(alpha: 0.14),
                const Color(0xFFF7FBF9),
                lightCard,
              ],
        stops: const [0.0, 0.45, 0.85],
      ),
      border: Border.all(
        color: isDark
            ? const Color(0xFF4FB89A).withValues(alpha: 0.24)
            : const Color(0xFF1F7A63).withValues(alpha: 0.16),
        width: isDark ? 0.7 : 0.8,
      ),
      boxShadow: isDark
          ? null
          : const [
              BoxShadow(
                color: Color(0x10134E3F),
                blurRadius: 28,
                offset: Offset(0, 8),
              ),
              BoxShadow(
                color: Color(0x0613221D),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
    );
  }

  /// Jade-tinted AI stage card for the Home C-position quick-log bar and
  /// parsed AI confirmation cards.
  static BoxDecoration aiStageCardDecoration(
    BuildContext context, {
    double radius = cardRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF132520), Color(0xFF181C20)]
            : const [Color(0xFFF2FAF6), Color(0xFFFFFFFF)],
      ),
      border: Border.all(
        color: isDark
            ? const Color(0xFF4FB89A).withValues(alpha: 0.24)
            : const Color(0xFF1F7A63).withValues(alpha: 0.18),
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: const Color(0xFF134E3F).withValues(alpha: 0.06),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
    );
  }

  /// Soft champagne-gold membership card with subtle aurora glow.
  static BoxDecoration proAuroraDecoration(
    BuildContext context, {
    double radius = cardRadius,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: isDark ? darkCard : lightCard,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF282114), Color(0xFF1B1D24)]
            : const [Color(0xFFFBF4E4), Color(0xFFFFFFFF)],
      ),
      border: Border.all(
        color: warmGold.withValues(alpha: isDark ? 0.32 : 0.28),
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: warmGold.withValues(alpha: 0.10),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
    );
  }

  /// Quick Add amount stage with delicate jade wash.
  static BoxDecoration amountStageDecoration(
    BuildContext context, {
    double radius = 22,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      color: isDark ? const Color(0xFF142520) : const Color(0xFFF1F7F4),
      border: Border.all(
        color: isDark
            ? const Color(0xFF4FB89A).withValues(alpha: 0.22)
            : const Color(0xFF1F7A63).withValues(alpha: 0.14),
        width: 1,
      ),
      boxShadow: isDark
          ? null
          : [
              BoxShadow(
                color: const Color(0xFF134E3F).withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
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
          onPrimaryContainer: deepEmerald,
          secondary: const Color(0xFF2E856E),
          surface: lightCanvas,
          surfaceContainerLowest: lightCard,
          surfaceContainerLow: lightCard,
          surfaceContainer: lightTonalFill,
          surfaceContainerHigh: lightTonalFill,
          surfaceContainerHighest: lightTonalFill,
          onSurface: const Color(0xFF13221D),
          onSurfaceVariant: const Color(0xFF5D6E68),
          outline: const Color(0xFFCBD6D2),
          outlineVariant: const Color(0xFFE3EAE7),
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
          onPrimary: const Color(0xFF0A241C),
          primaryContainer: const Color(0xFF153B30),
          onPrimaryContainer: const Color(0xFFCFF2E5),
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
