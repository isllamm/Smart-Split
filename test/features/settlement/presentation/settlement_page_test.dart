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
    'SettlementPage toggles Raw vs Simplified and records settlement',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      // Load sample trip with 4 multi-payer expenses
      await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dahab Trip 2026'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('go_to_settle_button')));
      await tester.pumpAndSettle();

      expect(find.text('Mark Settled'), findsWidgets);
      expect(find.textContaining('Simplified'), findsOneWidget);

      // Switch to Raw mode
      await tester.tap(find.textContaining('Raw'));
      await tester.pumpAndSettle();

      // Switch back to Simplified and settle first transfer
      await tester.tap(find.textContaining('Simplified'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mark Settled').first);
      await tester.pumpAndSettle();

      expect(find.text('Recorded Settlements'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
