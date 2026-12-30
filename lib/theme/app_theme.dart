import 'package:material_ui/material_ui.dart';

enum AppAccentTheme {
  crimson(
    label: 'Bordeaux',
    primary: Color(0xFFD63252),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF380D17),
    onContainer: Color(0xFFFFC9D3),
  ),
  emerald(
    label: 'Smaragd',
    primary: Color(0xFF1FA67A),
    onPrimary: Color(0xFF000000),
    container: Color(0xFF0B2E22),
    onContainer: Color(0xFFB5F2DA),
  ),
  royalPurple(
    label: 'Königs-Lila',
    primary: Color(0xFF9E5CF6),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF281340),
    onContainer: Color(0xFFE7D4FF),
  ),
  gold(
    label: 'Champagner',
    primary: Color(0xFFD9B24C),
    onPrimary: Color(0xFF000000),
    container: Color(0xFF30260A),
    onContainer: Color(0xFFFAEBBD),
  );

  const AppAccentTheme({
    required this.label,
    required this.primary,
    required this.onPrimary,
    required this.container,
    required this.onContainer,
  });

  final String label;
  final Color primary;
  final Color onPrimary;
  final Color container;
  final Color onContainer;

  static AppAccentTheme fromKey(String? key) {
    return AppAccentTheme.values.firstWhere(
      (e) => e.name == key,
      orElse: () => AppAccentTheme.crimson,
    );
  }
}

class AppTheme {
  static const Color pitchBlack = Color(0xFF000000);
  static const Color surfaceDark = Color(0xFF111111);
  static const Color cardDark = Color(0xFF181818);
  static const Color elevatedDark = Color(0xFF222222);
  static const Color borderDark = Color(0xFF2A2A2A);

  // Jewel-tone palette accents used across stats & highlights
  static const Color jewelCrimson = Color(0xFFD63252);
  static const Color jewelEmerald = Color(0xFF1FA67A);
  static const Color jewelPurple = Color(0xFF9E5CF6);
  static const Color jewelGold = Color(0xFFD9B24C);
  static const Color jewelSapphire = Color(0xFF3B82F6);

  // Default fallback accent constants (deep crimson, no pink)
  static const Color accent = jewelCrimson;
  static const Color accentMuted = Color(0xFF380D17);

  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color danger = Color(0xFFEF5350);
  static const Color warning = Color(0xFFFFB74D);
  static const Color success = Color(0xFF4CAF50);

  static ThemeData oledDark([
    AppAccentTheme accentTheme = AppAccentTheme.crimson,
  ]) {
    final primary = accentTheme.primary;
    final onPrimary = accentTheme.onPrimary;
    final primaryContainer = accentTheme.container;
    final onPrimaryContainer = accentTheme.onContainer;

    final colorScheme = ColorScheme.dark(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: jewelEmerald,
      onSecondary: pitchBlack,
      secondaryContainer: const Color(0xFF0B2E22),
      onSecondaryContainer: const Color(0xFFB5F2DA),
      tertiary: jewelPurple,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFF281340),
      onTertiaryContainer: const Color(0xFFE7D4FF),
      surface: pitchBlack,
      onSurface: textPrimary,
      surfaceContainerLowest: pitchBlack,
      surfaceContainerLow: surfaceDark,
      surfaceContainer: cardDark,
      surfaceContainerHigh: elevatedDark,
      surfaceContainerHighest: const Color(0xFF2C2C2C),
      onSurfaceVariant: textSecondary,
      outline: borderDark,
      outlineVariant: const Color(0xFF1F1F1F),
      error: danger,
      onError: pitchBlack,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: pitchBlack,
      canvasColor: pitchBlack,
      appBarTheme: const AppBarTheme(
        backgroundColor: pitchBlack,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderDark),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceDark,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceDark,
        surfaceTintColor: Colors.transparent,
        indicatorColor: primaryContainer,
        elevation: 0,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: textSecondary, size: 23);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        hintStyle: const TextStyle(color: Color(0xFF707070)),
        labelStyle: const TextStyle(color: textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardDark,
        selectedColor: primaryContainer,
        side: const BorderSide(color: borderDark),
        labelStyle: const TextStyle(color: textPrimary, fontSize: 13),
        secondaryLabelStyle: TextStyle(color: onPrimaryContainer, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderDark,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevatedDark,
        contentTextStyle: const TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark),
        ),
      ),
    );
  }
}
