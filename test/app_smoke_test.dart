import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/l10n/locale_cubit.dart';
import 'package:smart_split/core/theme/theme_cubit.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    await sl.reset();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await configureDependencies(database: db);
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets('renders GroupsDashboard in English LTR and switches to AR RTL', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    expect(find.text('Smart Split'), findsOneWidget);
    expect(find.text('No groups yet'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    expect(find.text('سمارت سبليت'), findsOneWidget);
    expect(find.text('لا توجد مجموعات بعد'), findsOneWidget);
    expect(sl<LocaleCubit>().state, const Locale('ar'));
    expect(sl<ThemeCubit>().state, ThemeMode.dark);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
