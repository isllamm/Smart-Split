import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/di/injection.dart';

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

  testWidgets('opens AnalyticsPage from GroupDetailPage in EN LTR', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dahab Trip 2026'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open_analytics_button')));
    await tester.pumpAndSettle();

    expect(find.text('By Category'), findsOneWidget);
    expect(find.textContaining('Top Contributor'), findsOneWidget);
    expect(find.text('Member Contributions vs Fair Share'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'opens AnalyticsPage in Arabic RTL Dark mode and opens Share preview sheet',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('العربية'));
      await tester.tap(find.byIcon(Icons.dark_mode));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('رحلة دهب ٢٠٢٦'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('go_to_settle_button')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('open_share_summary_button')),
        200,
      );
      await tester.tap(find.byKey(const ValueKey('open_share_summary_button')));
      await tester.pumpAndSettle();

      expect(find.text('تصدير PDF'), findsOneWidget);
      expect(find.text('مشاركة كصورة'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
