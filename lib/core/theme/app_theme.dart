import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/app_colors_extension.dart';
import 'package:smart_split/core/theme/app_spacing.dart';
import 'package:smart_split/core/theme/app_typography.dart';

/// Material 3 Light and Dark [ThemeData] builders for Smart Split.
abstract final class AppTheme {
  /// Light Material 3 theme using Emerald/Teal/Slate semantic tokens.
  static ThemeData light() =>
      _build(brightness: Brightness.light, colors: AppColorsExtension.light);

  /// Dark Material 3 theme using Emerald/Teal/Slate semantic tokens.
  static ThemeData dark() =>
      _build(brightness: Brightness.dark, colors: AppColorsExtension.dark);

  static ThemeData _build({
    required Brightness brightness,
    required AppColorsExtension colors,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: isDark ? const Color(0xFF022C22) : Colors.white,
      secondary: colors.secondary,
      onSecondary: Colors.white,
      error: colors.debtNegative,
      onError: Colors.white,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      surfaceContainerHighest: colors.surfaceVariant,
      outline: colors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      textTheme: AppTypography.textTheme(
        primaryColor: colors.textPrimary,
        secondaryColor: colors.textSecondary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(color: colors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
        ),
      ),
      extensions: [colors],
    );
  }
}
