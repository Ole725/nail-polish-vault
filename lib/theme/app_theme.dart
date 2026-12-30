import 'package:material_ui/material_ui.dart';

enum AppAccentTheme {
  crimson(
    label: 'Bordeaux',
    primary: Color(0xFF8C142B),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF420A16),
    onContainer: Color(0xFFFFFFFF),
  ),
  emerald(
    label: 'Smaragd',
    primary: Color(0xFF116B4F),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF0A2E22),
    onContainer: Color(0xFFFFFFFF),
  ),
  royalPurple(
    label: 'Königs-Lila',
    primary: Color(0xFF5E248F),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF281040),
    onContainer: Color(0xFFFFFFFF),
  ),
  gold(
    label: 'Gold',
    primary: Color(0xFF96721A),
    onPrimary: Color(0xFFFFFFFF),
    container: Color(0xFF2E2208),
    onContainer: Color(0xFFFFFFFF),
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

  // Rich jewel-tone palette used for multi-color accents & stats
  static const Color jewelCrimson = Color(0xFFB31B38);
  static const Color jewelEmerald = Color(0xFF178F6A);
  static const Color jewelPurple = Color(0xFF7D3AC1);
  static const Color jewelGold = Color(0xFFC99B2E);
  static const Color jewelSapphire = Color(0xFF2563EB);

  // Default fallback accent constants (deep dark Bordeaux, zero pink)
  static const Color accent = Color(0xFF8C142B);
  static const Color accentMuted = Color(0xFF420A16);

  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9E9E9E);
  static const Color danger = Color(0xFFCF3A3A);
  static const Color warning = Color(0xFFE6A23C);
  static const Color success = Color(0xFF3FA36C);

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
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFF0A2E22),
      onSecondaryContainer: Colors.white,
      tertiary: jewelPurple,
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFF281040),
      onTertiaryContainer: Colors.white,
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
      onError: Colors.white,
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderDark),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textPrimary,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceDark,
        surfaceTintColor: Colors.transparent,
        indicatorColor: primary,
        elevation: 0,
        height: 70,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white, size: 23);
          }
          return const IconThemeData(color: textSecondary, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.14),
            width: 1,
          ),
        ),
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
        selectedColor: primary,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: borderDark),
        labelStyle: const TextStyle(color: textPrimary, fontSize: 13),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return primary;
            return cardDark;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return textSecondary;
          }),
          side: const WidgetStatePropertyAll(BorderSide(color: borderDark)),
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
