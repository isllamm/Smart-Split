import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';

void main() {
  group('ThemeCubit', () {
    blocTest<ThemeCubit, ThemeMode>(
      'toggles between light and dark modes',
      build: ThemeCubit.new,
      act: (cubit) => cubit
        ..toggleTheme()
        ..toggleTheme(),
      expect: () => [ThemeMode.dark, ThemeMode.light],
    );

    blocTest<ThemeCubit, ThemeMode>(
      'sets explicit ThemeMode',
      build: ThemeCubit.new,
      act: (cubit) => cubit.setThemeMode(ThemeMode.system),
      expect: () => [ThemeMode.system],
    );
  });
}
