import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/features/export/presentation/widgets/shareable_summary_card.dart';

Future<void> _resetAppState() async {
  await sl.reset();
  final docsDir = await getApplicationDocumentsDirectory();
  for (final suffix in ['', '-wal', '-shm']) {
    final file = File(p.join(docsDir.path, 'smart_split.sqlite$suffix'));
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
  await configureDependencies();
}

Future<void> _capture(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String name, {
  Duration extraDelay = const Duration(milliseconds: 500),
}) async {
  await tester.pumpAndSettle();
  final scaffoldFinder = find.byType(Scaffold);
  if (scaffoldFinder.evaluate().isNotEmpty) {
    ScaffoldMessenger.of(tester.element(scaffoldFinder.first)).clearSnackBars();
    await tester.pumpAndSettle();
  }
  await Future<void>.delayed(extraDelay);
  await tester.pumpAndSettle();
  await binding.takeScreenshot(name);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('captures English LTR Light showcase across all 5 screens', (
    tester,
  ) async {
    await _resetAppState();
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
    await _capture(tester, binding, '01_dashboard_en_light');

    await tester.tap(find.text('Dahab Trip 2026'));
    await _capture(tester, binding, '02_group_detail_en_light');

    await tester.tap(find.text('Scan Receipt (AI)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('try_sample_receipt_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Split All').first);
    await _capture(tester, binding, '03_split_canvas_en_light');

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
    await tester.tap(find.byKey(const ValueKey('confirm_split_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('go_to_settle_button')));
    await _capture(tester, binding, '04_settlements_en_light');

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open_share_summary_button')),
      200,
    );
    await tester.tap(find.byKey(const ValueKey('open_share_summary_button')));
    await _capture(tester, binding, '06_share_card_en_light');

    Navigator.of(tester.element(find.byType(ShareSummaryPreviewSheet))).pop();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open_analytics_button')));
    await _capture(
      tester,
      binding,
      '05_analytics_en_light',
      extraDelay: const Duration(milliseconds: 700),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('captures Arabic RTL Dark showcase screenshots', (tester) async {
    await _resetAppState();
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية'));
    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
    await _capture(tester, binding, '07_dashboard_ar_dark');

    await tester.tap(find.text('رحلة دهب ٢٠٢٦'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مسح فاتورة (AI)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('try_sample_receipt_button')));
    await _capture(tester, binding, '08_split_canvas_ar_dark');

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
    await tester.tap(find.byKey(const ValueKey('confirm_split_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open_analytics_button')));
    await _capture(
      tester,
      binding,
      '09_analytics_ar_dark',
      extraDelay: const Duration(milliseconds: 700),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });
}
