import 'package:diary_app/app/app.dart';
import 'package:diary_app/core/database/app_database.dart';
import 'package:diary_app/core/database/database_provider.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Lets real database work finish, then rebuilds. pumpAndSettle alone can't
/// be used while a progress spinner animates.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('write an entry with a mood and see it on the timeline', (
    tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const DiaryApp(),
      ),
    );
    await settle(tester);
    expect(find.text('How was today, in one line?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('new-entry')));
    await settle(tester);

    await tester.tap(find.byKey(const Key('mood-5')));
    await tester.enterText(
      find.byKey(const Key('entry-text-0')),
      'Shipped the first build',
    );
    await tester.tap(find.byKey(const Key('save-entry')));
    await settle(tester);

    expect(find.text('Shipped the first build'), findsOneWidget);
    expect(find.text('😄'), findsOneWidget);

    // Dispose the tree so drift's stream timers finish before the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
    await tester.pump(const Duration(seconds: 1));
  });
}
