import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Synchronous [Cubit] managing the active application [Locale] (`en` / `ar`).
final class LocaleCubit extends Cubit<Locale> {
  /// Creates a [LocaleCubit] defaulting to English (`en`).
  new({Locale initialLocale = const Locale('en')}) : super(initialLocale);

  /// Supported application locales.
  static const List<Locale> supportedLocales = [Locale('en'), Locale('ar')];

  /// Explicitly switches to [locale] if supported.
  void setLocale(Locale locale) {
    if (locale.languageCode == 'ar') {
      emit(const Locale('ar'));
    } else {
      emit(const Locale('en'));
    }
  }

  /// Toggles between English (`LTR`) and Arabic (`RTL`).
  void toggleLocale() {
    emit(state.languageCode == 'ar' ? const Locale('en') : const Locale('ar'));
  }
}
