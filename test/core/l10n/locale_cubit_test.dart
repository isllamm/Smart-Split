import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';

void main() {
  group('LocaleCubit', () {
    blocTest<LocaleCubit, Locale>(
      'toggles between en (LTR) and ar (RTL)',
      build: LocaleCubit.new,
      act: (cubit) => cubit
        ..toggleLocale()
        ..toggleLocale(),
      expect: () => [const Locale('ar'), const Locale('en')],
    );

    blocTest<LocaleCubit, Locale>(
      'normalizes unsupported locale codes to en',
      build: LocaleCubit.new,
      act: (cubit) => cubit
        ..setLocale(const Locale('ar'))
        ..setLocale(const Locale('fr')),
      expect: () => [const Locale('ar'), const Locale('en')],
    );
  });
}
