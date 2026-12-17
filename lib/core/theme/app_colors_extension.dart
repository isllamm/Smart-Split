import 'package:material_ui/material_ui.dart';

/// Semantic Material 3 color tokens for Smart Split across Light and Dark
/// modes, synchronized with `docs/prototype/index.html`.
@immutable
final class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  /// Creates an [AppColorsExtension].
  const new({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.primary,
    required this.secondary,
    required this.owedPositive,
    required this.debtNegative,
    required this.warning,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
  });

  /// Light mode semantic color palette.
  static const AppColorsExtension light = AppColorsExtension(
    background: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFF1F5F9),
    primary: Color(0xFF059669),
    secondary: Color(0xFF0D9488),
    owedPositive: Color(0xFF059669),
    debtNegative: Color(0xFFE11D48),
    warning: Color(0xFFD97706),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    border: Color(0xFFE2E8F0),
  );

  /// Dark mode semantic color palette.
  static const AppColorsExtension dark = AppColorsExtension(
    background: Color(0xFF0B1120),
    surface: Color(0xFF111827),
    surfaceVariant: Color(0xFF1E293B),
    primary: Color(0xFF10B981),
    secondary: Color(0xFF14B8A6),
    owedPositive: Color(0xFF34D399),
    debtNegative: Color(0xFFFB7185),
    warning: Color(0xFFFBBF24),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    border: Color(0xFF1E293B),
  );

  /// Main scaffold canvas background.
  final Color background;

  /// Elevated card and sheet background.
  final Color surface;

  /// Subtle recessed container or segmented control track background.
  final Color surfaceVariant;

  /// Brand primary emerald accent.
  final Color primary;

  /// Brand secondary teal accent.
  final Color secondary;

  /// Semantic positive balance ("owed to you") color.
  final Color owedPositive;

  /// Semantic negative balance ("you owe") color.
  final Color debtNegative;

  /// Pending offline sync / attention color.
  final Color warning;

  /// Primary high-contrast foreground text color.
  final Color textPrimary;

  /// Muted secondary foreground text color.
  final Color textSecondary;

  /// Hairline card and divider border color.
  final Color border;

  @override
  AppColorsExtension copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? primary,
    Color? secondary,
    Color? owedPositive,
    Color? debtNegative,
    Color? warning,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
  }) {
    return AppColorsExtension(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      owedPositive: owedPositive ?? this.owedPositive,
      debtNegative: debtNegative ?? this.debtNegative,
      warning: warning ?? this.warning,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
    );
  }

  @override
  AppColorsExtension lerp(
    covariant ThemeExtension<AppColorsExtension>? other,
    double t,
  ) {
    if (other is! AppColorsExtension) {
      return this;
    }
    return AppColorsExtension(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      owedPositive: Color.lerp(owedPositive, other.owedPositive, t)!,
      debtNegative: Color.lerp(debtNegative, other.debtNegative, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

/// Convenience accessor for [AppColorsExtension] from [BuildContext].
extension AppColorsContext on BuildContext {
  /// Returns the active [AppColorsExtension] from the nearest [Theme].
  AppColorsExtension get appColors =>
      Theme.of(this).extension<AppColorsExtension>() ??
      AppColorsExtension.light;
}
