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
    'scans sample receipt, verifies invariant, and commits split to Drift',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      // Seed Dahab Trip 2026 & open GroupDetailPage
      await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dahab Trip 2026'));
      await tester.pumpAndSettle();

      // Navigate to ReceiptScannerPage -> load sample Zooba receipt
      await tester.tap(find.text('Scan Receipt (AI)'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('try_sample_receipt_button')));
      await tester.pumpAndSettle();

      expect(find.text('Zooba Zamalek'), findsOneWidget);
      expect(find.text('Taameya Platter (x2)'), findsOneWidget);

      // Tap Split All on the first item, scroll down, and verify invariant OK
      await tester.tap(find.text('Split All').first);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('confirm_split_button')),
        250,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('split_canvas_list')),
          matching: find.byWidgetPredicate(
            (widget) => widget is Scrollable && widget.axis == Axis.vertical,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Invariant Verified'), findsOneWidget);

      // Commit itemized receipt to Drift & return to GroupDetailPage
      await tester.tap(find.byKey(const ValueKey('confirm_split_button')));
      await tester.pumpAndSettle();

      expect(find.text('Zooba Zamalek'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'renders bilingual sample receipt cleanly in Arabic RTL Dark mode',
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

      await tester.tap(find.text('مسح فاتورة (AI)'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('try_sample_receipt_button')));
      await tester.pumpAndSettle();

      expect(find.text('زوبا الزمالك'), findsOneWidget);
      expect(find.text('طبق طعمية (×٢)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
