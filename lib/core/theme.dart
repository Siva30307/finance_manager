import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Provides the application's Material 3 light and dark themes.
///
/// Uses [ColorScheme.fromSeed] with a blue primary seed color for
/// consistent, harmonious color generation. Typography is handled
/// via Google Fonts (Outfit for display/headlines, Inter for body).
class AppTheme {
  // Prevent instantiation.
  AppTheme._();

  /// The seed color used to generate both light and dark color schemes.
  static const Color _seedColor = Color(0xFF1565C0);

  /// Standard border radius for cards and large surfaces.
  static const double _cardRadius = 16.0;

  /// Standard border radius for buttons and interactive elements.
  static const double _buttonRadius = 12.0;

  /// Standard border radius for input fields.
  static const double _inputRadius = 12.0;

  // ---------------------------------------------------------------------------
  // Typography
  // ---------------------------------------------------------------------------

  /// Builds a [TextTheme] that uses Outfit for display/headline/title styles
  /// and Inter for body/label styles, adapted to the given [baseColor].
  static TextTheme _buildTextTheme(Color baseColor) {
    final Color onSurface = baseColor;

    final TextTheme headlineFont = GoogleFonts.outfitTextTheme();
    final TextTheme bodyFont = GoogleFonts.interTextTheme();

    return TextTheme(
      // Display styles – Outfit
      displayLarge: headlineFont.displayLarge?.copyWith(color: onSurface),
      displayMedium: headlineFont.displayMedium?.copyWith(color: onSurface),
      displaySmall: headlineFont.displaySmall?.copyWith(color: onSurface),

      // Headline styles – Outfit
      headlineLarge: headlineFont.headlineLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
      ),
      headlineMedium: headlineFont.headlineMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: headlineFont.headlineSmall?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
      ),

      // Title styles – Outfit
      titleLarge: headlineFont.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: headlineFont.titleMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w500,
      ),
      titleSmall: headlineFont.titleSmall?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w500,
      ),

      // Body styles – Inter
      bodyLarge: bodyFont.bodyLarge?.copyWith(color: onSurface),
      bodyMedium: bodyFont.bodyMedium?.copyWith(color: onSurface),
      bodySmall: bodyFont.bodySmall?.copyWith(color: onSurface),

      // Label styles – Inter
      labelLarge: bodyFont.labelLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: bodyFont.labelMedium?.copyWith(color: onSurface),
      labelSmall: bodyFont.labelSmall?.copyWith(color: onSurface),
    );
  }

  // ---------------------------------------------------------------------------
  // Component themes (shared helpers)
  // ---------------------------------------------------------------------------

  static AppBarTheme _appBarTheme(ColorScheme cs) {
    return AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 2,
      backgroundColor: cs.surface,
      foregroundColor: cs.onSurface,
      surfaceTintColor: cs.surfaceTint,
      titleTextStyle: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    );
  }

  static CardThemeData _cardTheme(ColorScheme cs) {
    return CardThemeData(
      elevation: 0.5,
      shadowColor: cs.shadow.withValues(alpha: 0.3),
      surfaceTintColor: cs.surfaceTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    );
  }

  static ElevatedButtonThemeData _elevatedButtonTheme(ColorScheme cs) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 1,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        shadowColor: cs.shadow.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static OutlinedButtonThemeData _outlinedButtonTheme(ColorScheme cs) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        foregroundColor: cs.primary,
        side: BorderSide(color: cs.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static TextButtonThemeData _textButtonTheme(ColorScheme cs) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        foregroundColor: cs.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        textStyle: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static InputDecorationTheme _inputDecorationTheme(ColorScheme cs) {
    final OutlineInputBorder enabledBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_inputRadius),
      borderSide: BorderSide(color: cs.outline.withValues(alpha: 0.5)),
    );

    final OutlineInputBorder focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_inputRadius),
      borderSide: BorderSide(color: cs.primary, width: 2),
    );

    final OutlineInputBorder errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_inputRadius),
      borderSide: BorderSide(color: cs.error),
    );

    final OutlineInputBorder focusedErrorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_inputRadius),
      borderSide: BorderSide(color: cs.error, width: 2),
    );

    return InputDecorationTheme(
      filled: true,
      fillColor: cs.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: enabledBorder,
      enabledBorder: enabledBorder,
      focusedBorder: focusedBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: focusedErrorBorder,
      labelStyle: GoogleFonts.inter(color: cs.onSurfaceVariant),
      hintStyle: GoogleFonts.inter(color: cs.onSurfaceVariant.withValues(alpha: 0.6)),
      prefixIconColor: cs.onSurfaceVariant,
      suffixIconColor: cs.onSurfaceVariant,
    );
  }

  static FloatingActionButtonThemeData _fabTheme(ColorScheme cs) {
    return FloatingActionButtonThemeData(
      elevation: 3,
      highlightElevation: 6,
      backgroundColor: cs.primaryContainer,
      foregroundColor: cs.onPrimaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
      ),
    );
  }

  static BottomNavigationBarThemeData _bottomNavTheme(ColorScheme cs) {
    return BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      elevation: 4,
      backgroundColor: cs.surface,
      selectedItemColor: cs.primary,
      unselectedItemColor: cs.onSurfaceVariant,
      selectedLabelStyle: GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.inter(fontSize: 12),
      showUnselectedLabels: true,
    );
  }

  static NavigationBarThemeData _navigationBarTheme(ColorScheme cs) {
    return NavigationBarThemeData(
      elevation: 2,
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      indicatorColor: cs.secondaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }

  static ChipThemeData _chipTheme(ColorScheme cs) {
    return ChipThemeData(
      backgroundColor: cs.surfaceContainerLow,
      selectedColor: cs.secondaryContainer,
      disabledColor: cs.surfaceContainerLowest,
      labelStyle: GoogleFonts.inter(fontSize: 13),
      secondaryLabelStyle: GoogleFonts.inter(fontSize: 13),
      side: BorderSide(color: cs.outline.withValues(alpha: 0.3)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_buttonRadius),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  static DataTableThemeData _dataTableTheme(ColorScheme cs) {
    return DataTableThemeData(
      headingRowColor: WidgetStatePropertyAll(cs.surfaceContainerLow),
      dataRowColor: WidgetStatePropertyAll(cs.surface),
      headingTextStyle: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
      dataTextStyle: GoogleFonts.inter(fontSize: 13, color: cs.onSurface),
      dividerThickness: 0.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_cardRadius),
        color: cs.surface,
      ),
    );
  }

  static SnackBarThemeData _snackBarTheme(ColorScheme cs) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: cs.inverseSurface,
      contentTextStyle: GoogleFonts.inter(color: cs.onInverseSurface),
      actionTextColor: cs.inversePrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_buttonRadius),
      ),
      elevation: 4,
    );
  }

  static DialogThemeData _dialogTheme(ColorScheme cs) {
    return DialogThemeData(
      elevation: 6,
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius + 8),
      ),
      titleTextStyle: GoogleFonts.outfit(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
      contentTextStyle: GoogleFonts.inter(fontSize: 14, color: cs.onSurfaceVariant),
    );
  }

  static BottomSheetThemeData _bottomSheetTheme(ColorScheme cs) {
    return BottomSheetThemeData(
      backgroundColor: cs.surface,
      surfaceTintColor: cs.surfaceTint,
      elevation: 4,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  static DividerThemeData _dividerTheme(ColorScheme cs) {
    return DividerThemeData(
      color: cs.outlineVariant.withValues(alpha: 0.5),
      thickness: 0.5,
      space: 1,
    );
  }

  // ---------------------------------------------------------------------------
  // Public themes
  // ---------------------------------------------------------------------------

  /// Light Material 3 theme.
  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.light,
      textTheme: _buildTextTheme(colorScheme.onSurface),
      appBarTheme: _appBarTheme(colorScheme),
      cardTheme: _cardTheme(colorScheme),
      elevatedButtonTheme: _elevatedButtonTheme(colorScheme),
      outlinedButtonTheme: _outlinedButtonTheme(colorScheme),
      textButtonTheme: _textButtonTheme(colorScheme),
      inputDecorationTheme: _inputDecorationTheme(colorScheme),
      floatingActionButtonTheme: _fabTheme(colorScheme),
      bottomNavigationBarTheme: _bottomNavTheme(colorScheme),
      navigationBarTheme: _navigationBarTheme(colorScheme),
      chipTheme: _chipTheme(colorScheme),
      dataTableTheme: _dataTableTheme(colorScheme),
      snackBarTheme: _snackBarTheme(colorScheme),
      dialogTheme: _dialogTheme(colorScheme),
      bottomSheetTheme: _bottomSheetTheme(colorScheme),
      dividerTheme: _dividerTheme(colorScheme),
      scaffoldBackgroundColor: colorScheme.surface,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }

  /// Dark Material 3 theme.
  static ThemeData get darkTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: Brightness.dark,
      textTheme: _buildTextTheme(colorScheme.onSurface),
      appBarTheme: _appBarTheme(colorScheme),
      cardTheme: _cardTheme(colorScheme),
      elevatedButtonTheme: _elevatedButtonTheme(colorScheme),
      outlinedButtonTheme: _outlinedButtonTheme(colorScheme),
      textButtonTheme: _textButtonTheme(colorScheme),
      inputDecorationTheme: _inputDecorationTheme(colorScheme),
      floatingActionButtonTheme: _fabTheme(colorScheme),
      bottomNavigationBarTheme: _bottomNavTheme(colorScheme),
      navigationBarTheme: _navigationBarTheme(colorScheme),
      chipTheme: _chipTheme(colorScheme),
      dataTableTheme: _dataTableTheme(colorScheme),
      snackBarTheme: _snackBarTheme(colorScheme),
      dialogTheme: _dialogTheme(colorScheme),
      bottomSheetTheme: _bottomSheetTheme(colorScheme),
      dividerTheme: _dividerTheme(colorScheme),
      scaffoldBackgroundColor: colorScheme.surface,
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }
}
