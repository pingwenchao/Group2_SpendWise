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
    return switch (this) {
      SpendWiseStatus.onTrack =>
        isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
      SpendWiseStatus.nearLimit =>
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      SpendWiseStatus.overBudget =>
        isDark ? const Color(0xFFF87171) : const Color(0xFFBE123C),
    };
  }
}

/// Baseline Material 3 Fintech Emerald theme tokens.
/// Full visual polish & reusable component library owned by UI/UX Designer
/// (`LI JINZE` / `feat/ui-design-system`).
class SpendWiseTheme {
  SpendWiseTheme._();

  static const Color deepEmerald = Color(0xFF064E3B);
  static const Color brandTeal = Color(0xFF0F766E);
  static const Color brightEmerald = Color(0xFF10B981);
  static const Color warmGold = Color(0xFFF59E0B);

  static const Color lightCanvas = Color(0xFFF5F7F6);
  static const Color darkCanvas = Color(0xFF0A1110);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepEmerald, brandTeal, Color(0xFF0D9488)],
  );

  static const List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: Color(0x0D0F172A),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static ThemeData light() => _build(
        seed: brandTeal,
        brightness: Brightness.light,
        scaffoldBackground: lightCanvas,
        cardColor: Colors.white,
        inputFill: const Color(0xFFEEF2F1),
      );

  static ThemeData dark() => _build(
        seed: brightEmerald,
        brightness: Brightness.dark,
        scaffoldBackground: darkCanvas,
        cardColor: const Color(0xFF131D1B),
        inputFill: const Color(0xFF1A2624),
      );

  static ThemeData _build({
    required Color seed,
    required Brightness brightness,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color inputFill,
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: brightness == Brightness.dark ? 0 : 0.6,
        shadowColor: const Color(0x140F172A),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: brightness == Brightness.dark
                ? const Color(0xFF22312E)
                : const Color(0xFFE7ECEB),
            width: 0.7,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 72,
      ),
    );
  }
}
