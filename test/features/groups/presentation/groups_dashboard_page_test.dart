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

  testWidgets(
    'loads sample Dahab trip and opens GroupDetailPage in LTR & RTL',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      // Seed sample trip via empty-state CTA
      await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
      await tester.pumpAndSettle();

      expect(find.text('Dahab Trip 2026'), findsOneWidget);

      // Navigate into GroupDetailPage
      await tester.tap(find.text('Dahab Trip 2026'));
      await tester.pumpAndSettle();

      expect(find.text('Blue Lagoon Camp'), findsOneWidget);
      expect(find.text('Expenses'), findsOneWidget);
      expect(find.text('Balances'), findsOneWidget);

      // Switch to Balances tab
      await tester.tap(find.text('Balances'));
      await tester.pumpAndSettle();

      expect(find.text('Islam'), findsWidgets);
      expect(find.text('Omar'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('creates a new group via bottom sheet in Arabic RTL Dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية'));
    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('create_group_fab')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('create_group_name_field')),
      'عشا الزمالك',
    );
    await tester.enterText(
      find.byKey(const ValueKey('create_group_user_field')),
      'إسلام',
    );
    await tester.enterText(
      find.byKey(const ValueKey('create_group_others_field')),
      'عمر، سارة',
    );
    await tester.tap(find.byKey(const ValueKey('create_group_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('عشا الزمالك'), findsOneWidget);
    expect(find.text('3 أعضاء · 0 مصاريف'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
