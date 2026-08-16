import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/picker_detail_screen.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late PickerRepository repository;
  late int pickerId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    repository = container.read(pickerRepositoryProvider);
    pickerId = await repository.createPicker('Dinner spots');
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpDetailScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: PickerDetailScreen(pickerId: pickerId)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('shows the empty state when there are no options',
      (tester) async {
    await pumpDetailScreen(tester);

    expect(find.text('No options yet'), findsOneWidget);
  });

  testWidgets('lists existing options', (tester) async {
    await tester.runAsync(() async {
      await repository.addOption(pickerId, 'Sushi');
      await repository.addOption(pickerId, 'Tacos');
    });

    await pumpDetailScreen(tester);

    expect(find.text('Sushi'), findsOneWidget);
    expect(find.text('Tacos'), findsOneWidget);
    expect(find.text('No options yet'), findsNothing);
  });

  testWidgets('adds an option via the FAB', (tester) async {
    await pumpDetailScreen(tester);

    await tester.tap(find.byTooltip('Add option'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Sushi');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.text('Sushi'), findsOneWidget);
    expect(find.text('No options yet'), findsNothing);
  });

  testWidgets('renames an option via the overflow menu', (tester) async {
    await tester.runAsync(() => repository.addOption(pickerId, 'Old label'));
    await pumpDetailScreen(tester);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Old label'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'New label');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(find.text('New label'), findsOneWidget);
    expect(find.text('Old label'), findsNothing);
  });

  group('delete', () {
    testWidgets('removes the option immediately and shows an undo snackbar',
        (tester) async {
      await tester.runAsync(() => repository.addOption(pickerId, 'Sushi'));
      await pumpDetailScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Delete'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      expect(find.text('No options yet'), findsOneWidget);
      expect(find.text('Deleted "Sushi"'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('undo restores the option', (tester) async {
      await tester.runAsync(() => repository.addOption(pickerId, 'Sushi'));
      await pumpDetailScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      // Let the snackbar finish its slide-in animation before tapping it.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('Undo'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sushi'), findsOneWidget);
      expect(find.text('No options yet'), findsNothing);

      // Flush the snackbar's pending auto-dismiss timer before teardown.
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
