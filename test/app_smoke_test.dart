import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await configureDependencies();
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'renders SmartSplitApp in English LTR and switches to Arabic RTL',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      expect(find.text('Smart Split'), findsOneWidget);
      expect(find.text('Phase 1: Foundation & Financial Core'), findsOneWidget);

      // Toggle to Arabic RTL & Dark Mode via UI buttons
      await tester.tap(find.text('العربية'));
      await tester.tap(find.byIcon(Icons.dark_mode));
      await tester.pumpAndSettle();

      expect(find.text('سمارت سبليت'), findsOneWidget);
      expect(find.text('المرحلة ١: الأساس والمحرك المالي'), findsOneWidget);
      expect(sl<LocaleCubit>().state, const Locale('ar'));
      expect(sl<ThemeCubit>().state, ThemeMode.dark);
    },
  );
}
