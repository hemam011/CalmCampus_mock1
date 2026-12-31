import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Lavender / purple / pastel palette
  static const seed = Color(0xFF8B7BC8);
  static const lavender = Color(0xFFC9B8F3);
  static const lavenderLight = Color(0xFFEDE7FA);
  static const lavenderMist = Color(0xFFF7F4FC);
  static const deepPurple = Color(0xFF5B4B8A);
  static const softPurple = Color(0xFF9A8BC4);
  static const blush = Color(0xFFF2D7E6);
  static const mint = Color(0xFFDCEFEA);
  static const peach = Color(0xFFF7E8DD);
  static const white = Color(0xFFFFFFFF);
  static const darkBg = Color(0xFF16131D);
  static const darkSurface = Color(0xFF1F1A2B);
  static const darkCard = Color(0xFF2A2438);
}

abstract final class AppTheme {
  static TextTheme _textTheme(ColorScheme colors) {
    return TextTheme(
      headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: colors.onSurface, letterSpacing: -0.5),
      headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: colors.onSurface, letterSpacing: -0.3),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: colors.onSurface),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: colors.onSurface),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.onSurface),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.onSurface),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: colors.onSurface),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: colors.onSurface),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: colors.onSurfaceVariant),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: colors.onSurface),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSurfaceVariant),
    );
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.light,
      primary: AppColors.deepPurple,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lavenderLight,
      onPrimaryContainer: AppColors.deepPurple,
      secondary: AppColors.softPurple,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFF0EAFB),
      onSecondaryContainer: AppColors.deepPurple,
      tertiary: const Color(0xFFB89BC9),
      surface: Colors.white,
      onSurface: const Color(0xFF2D2640),
      onSurfaceVariant: const Color(0xFF6B6480),
      surfaceContainerHighest: const Color(0xFFF1ECF8),
      outline: const Color(0xFFD8D0E8),
      outlineVariant: const Color(0xFFEAE4F3),
    );

    final textTheme = _textTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.lavenderMist,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        height: 72,
        indicatorColor: AppColors.lavenderLight,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: states.contains(WidgetState.selected) ? AppColors.deepPurple : scheme.onSurfaceVariant,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected) ? AppColors.deepPurple : scheme.onSurfaceVariant,
            )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outline)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outline)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 1.5)),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w500),
        selectedColor: AppColors.lavenderLight,
        backgroundColor: Colors.white,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: scheme.outlineVariant,
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
      primary: AppColors.lavender,
      onPrimary: const Color(0xFF2D2345),
      primaryContainer: const Color(0xFF3D3458),
      onPrimaryContainer: const Color(0xFFE9DFFF),
      secondary: const Color(0xFFD0C2EC),
      onSecondary: const Color(0xFF332A4A),
      secondaryContainer: const Color(0xFF3A3052),
      onSecondaryContainer: const Color(0xFFEBDDFF),
      tertiary: const Color(0xFFE7C3D8),
      surface: AppColors.darkSurface,
      onSurface: const Color(0xFFF1ECF7),
      onSurfaceVariant: const Color(0xFFC9C2D8),
      surfaceContainerHighest: const Color(0xFF332D42),
      outline: const Color(0xFF4A435C),
      outlineVariant: const Color(0xFF3A3448),
    );

    final textTheme = _textTheme(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.darkBg,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.darkCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        elevation: 0,
        height: 72,
        indicatorColor: const Color(0xFF3D3458),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 12,
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              color: states.contains(WidgetState.selected) ? AppColors.lavender : scheme.onSurfaceVariant,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected) ? AppColors.lavender : scheme.onSurfaceVariant,
            )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkCard,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outline)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outline)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 1.5)),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w500),
        selectedColor: const Color(0xFF3D3458),
        backgroundColor: AppColors.darkCard,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerColor: scheme.outlineVariant,
    );
  }
}
