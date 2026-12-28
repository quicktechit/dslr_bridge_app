import 'package:material_ui/material_ui.dart';

class AppTheme {
  AppTheme._();

  // Studio Pro Brand Colors - Harmonized Warm Gold rgb(200, 168, 111) & Deep Teal rgb(37, 65, 73)
  static const Color brandGold = Color(0xFFC8A86F); // rgb(200, 168, 111)
  static const Color amberGold = Color(0xFFC8A86F); // Alias to main gold
  static const Color deepTeal = Color(0xFF254149);  // rgb(37, 65, 73)
  static const Color electricCyan = Color(0xFF53B0C7);
  static const Color emeraldGreen = Color(0xFF52C4A5);
  static const Color rawBadge = Color(0xFFC8A86F);
  static const Color jpgBadge = Color(0xFF53B0C7);

  // Deep slate-teal contrast tone for dark theme
  static const Color darkWarmContrast = Color(0xFF0D181C);

  // Warm cream studio background color for light theme
  static const Color warmCreamBackground = Color(0xFFFFFCDF); // rgb(255, 252, 223)

  static const Color usbColor = Color(0xFF7C71ED);
  static const Color wifiColor = Color(0xFF38BDF8);
  static const Color ftpColor = Color(0xFFFB923C);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final scheme = isDark
        ? const ColorScheme.dark(
            surface: AppTheme.darkWarmContrast, // Deep dark slate teal (0xFF0D181C)
            surfaceContainerLow: Color(0xFF132227),
            surfaceContainer: Color(0xFF1A2B30),
            surfaceContainerHigh: Color(0xFF254149),
            surfaceContainerHighest: Color(0xFF31525C),
            onSurface: Color(0xFFEFF5F7),
            onSurfaceVariant: Color(0xFFA2B8C0),
            primary: Color(0xFFC8A86F),
            onPrimary: Color(0xFF0D181C),
            primaryContainer: Color(0xFF3B321F),
            onPrimaryContainer: Color(0xFFF4E9D5),
            secondary: Color(0xFF254149),
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFF1E353C),
            onSecondaryContainer: Color(0xFFC5E0E8),
            tertiary: Color(0xFF52C4A5),
            onTertiary: Color(0xFF0D3328),
            tertiaryContainer: Color(0xFF17473B),
            onTertiaryContainer: Color(0xFFB8F0E2),
            error: Color(0xFFFF6B6B),
            onError: Color(0xFF521414),
            errorContainer: Color(0xFF421E1E),
            onErrorContainer: Color(0xFFFFC0C0),
            outline: Color(0xFF456570),
            outlineVariant: Color(0xFF2C454D),
          )
        : const ColorScheme.light(
            surface: AppTheme.warmCreamBackground, // Warm Cream Studio Background (0xFFFFFCDF)
            surfaceContainerLow: Color(0xFFFAF6E4),
            surfaceContainer: Color(0xFFFFFFFF), // Pure White Cards floating over cream background
            surfaceContainerHigh: Color(0xFFF6F0D8),
            surfaceContainerHighest: Color(0xFFEDE5C5),
            onSurface: Color(0xFF0D181C), // Deep dark text contrast
            onSurfaceVariant: Color(0xFF476068),
            primary: Color(0xFFC8A86F), // Main Gold
            onPrimary: Color(0xFFFFFFFF),
            primaryContainer: Color(0xFFFAF3E6),
            onPrimaryContainer: Color(0xFF4A391D),
            secondary: Color(0xFF254149), // Deep Teal
            onSecondary: Color(0xFFFFFFFF),
            secondaryContainer: Color(0xFFE5F0F3),
            onSecondaryContainer: Color(0xFF142429),
            tertiary: Color(0xFF059669),
            onTertiary: Color(0xFFFFFFFF),
            tertiaryContainer: Color(0xFFD1FAE5),
            onTertiaryContainer: Color(0xFF065F46),
            error: Color(0xFFDC2626),
            onError: Color(0xFFFFFFFF),
            errorContainer: Color(0xFFFEE2E2),
            onErrorContainer: Color(0xFF991B1B),
            outline: Color(0xFFC5D2D6),
            outlineVariant: Color(0xFFE5EEF0),
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: isDark ? 0 : 2,
        shadowColor: isDark
            ? const Color(0xFF000000).withValues(alpha: 0.3)
            : const Color(0xFF254149).withValues(alpha: 0.08),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outlineVariant,
            width: 1,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: scheme.primary);
          }
          return IconThemeData(color: scheme.onSurfaceVariant);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            );
          }
          return TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: scheme.outline),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 6,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(fontSize: 13, color: scheme.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF254149) : const Color(0xFF1B3037),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
        space: 24,
        thickness: 1,
      ),
    );
  }
}

