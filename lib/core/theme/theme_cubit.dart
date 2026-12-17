import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Synchronous [Cubit] managing the active [ThemeMode] (Light / Dark).
final class ThemeCubit extends Cubit<ThemeMode> {
  /// Creates a [ThemeCubit] defaulting to [ThemeMode.light].
  new({ThemeMode initialMode = ThemeMode.light}) : super(initialMode);

  /// Explicitly switches to [mode].
  void setThemeMode(ThemeMode mode) => emit(mode);

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark].
  void toggleTheme() {
    emit(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}
