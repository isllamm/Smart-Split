import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_split/app.dart';
import 'package:smart_split/core/database/app_database.dart';
import 'package:smart_split/core/di/injection.dart';
import 'package:smart_split/core/router/app_router.dart';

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

  testWidgets('opens LoginPage from dashboard in English LTR and Arabic RTL', (
    tester,
  ) async {
    await tester.pumpWidget(const SmartSplitApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open_auth_button')));
    await tester.pumpAndSettle();

    expect(find.text('Account & Cloud Sync'), findsOneWidget);
    expect(find.text('Offline Guest Mode'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('continue_guest_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية'));
    await tester.tap(find.byIcon(Icons.dark_mode));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open_auth_button')));
    await tester.pumpAndSettle();

    expect(find.text('الحساب والمزامنة السحابية'), findsOneWidget);
    expect(find.text('وضع الضيف المحلي'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'deep link /join/:inviteCode navigates cleanly to seeded local group',
    (tester) async {
      await tester.pumpWidget(const SmartSplitApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('load_demo_trip_button')));
      await tester.pumpAndSettle();

      final groupIds = await db.groupsDao.getActiveGroupIds();
      final group = await db.groupsDao.getGroupRowById(groupIds.first);
      expect(group, isNotNull);

      sl<AppRouter>().router.go('/join/${group!.inviteCode}');
      await tester.pumpAndSettle();

      expect(find.text('Join Group'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('join_group_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Dahab Trip 2026'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}
