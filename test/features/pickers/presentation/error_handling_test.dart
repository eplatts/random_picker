import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/categories_screen.dart';
import 'package:random_picker/features/pickers/presentation/screens/home_screen.dart';
import 'package:random_picker/features/pickers/presentation/screens/picker_detail_screen.dart';

import '../../../helpers/failing_picker_repository.dart';

void main() {
  late AppDatabase db;
  late FailingPickerRepository repository;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = FailingPickerRepository(DriftPickerRepository(db));
    container = ProviderContainer(
      overrides: [pickerRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: home),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  Future<void> settleWrites(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('a failed create keeps the sheet open with an inline error', (
    tester,
  ) async {
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byTooltip('New picker'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Movies');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await settleWrites(tester);

    expect(find.text('Could not save. Please try again.'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Movies'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submitting again after a failure succeeds', (tester) async {
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byTooltip('New picker'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Movies');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await settleWrites(tester);
    expect(find.text('Could not save. Please try again.'), findsOneWidget);

    repository.failWrites = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await settleWrites(tester);
    await tester.pumpAndSettle();

    expect(find.text('Could not save. Please try again.'), findsNothing);
    expect(find.text('Movies'), findsOneWidget);
  });

  testWidgets('typing clears the inline save error', (tester) async {
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byTooltip('New picker'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Movies');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await settleWrites(tester);

    await tester.enterText(find.byType(TextFormField), 'Movies 2');
    await tester.pump();

    expect(find.text('Could not save. Please try again.'), findsNothing);
  });

  testWidgets('a failed picker delete shows a snackbar', (tester) async {
    await tester.runAsync(() => repository.createPicker('Movies'));
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not delete the picker. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Movies'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed favorite toggle shows a snackbar and changes nothing', (
    tester,
  ) async {
    await tester.runAsync(() => repository.createPicker('Movies'));
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byTooltip('Add Movies to favorites'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not update favorites. Please try again.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Add Movies to favorites'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed category assignment shows a snackbar', (tester) async {
    await tester.runAsync(() async {
      await repository.createCategory('Food');
      await repository.createPicker('Movies');
    });
    await pump(tester, const HomeScreen());

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Category…'));
    await tester.pumpAndSettle();
    repository.failWrites = true;
    await tester.tap(find.widgetWithText(ListTile, 'Food'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not change the category. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('0 options · Food'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed category delete shows a snackbar and keeps it', (
    tester,
  ) async {
    await tester.runAsync(() => repository.createCategory('Food'));
    await pump(tester, const CategoriesScreen());
    repository.failWrites = true;

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not delete the category. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('Deleted "Food"'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed category Undo shows a snackbar', (tester) async {
    await tester.runAsync(() => repository.createCategory('Food'));
    await pump(tester, const CategoriesScreen());

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settleWrites(tester);
    await tester.pump(const Duration(seconds: 1));

    repository.failWrites = true;
    await tester.tap(find.text('Undo'));
    await settleWrites(tester);
    // The failure snackbar queues behind the dismissing undo snackbar.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Could not restore the category.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed picker duplicate shows a snackbar and adds no copy', (
    tester,
  ) async {
    await tester.runAsync(() => repository.createPicker('Movies'));
    await pump(tester, const HomeScreen());
    repository.failWrites = true;

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not duplicate the picker. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Movies copy'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed option delete shows a snackbar and keeps the option', (
    tester,
  ) async {
    final pickerId = await tester.runAsync(
      () => repository.createPicker('Dinner'),
    );
    await tester.runAsync(() => repository.addOption(pickerId!, 'Sushi'));
    await pump(tester, PickerDetailScreen(pickerId: pickerId!));
    repository.failWrites = true;

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settleWrites(tester);
    await tester.pump();

    expect(
      find.text('Could not delete the option. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Sushi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a failed undo shows a snackbar', (tester) async {
    final pickerId = await tester.runAsync(
      () => repository.createPicker('Dinner'),
    );
    await tester.runAsync(() => repository.addOption(pickerId!, 'Sushi'));
    await pump(tester, PickerDetailScreen(pickerId: pickerId!));

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await settleWrites(tester);
    await tester.pump(const Duration(seconds: 1));

    repository.failWrites = true;
    await tester.tap(find.text('Undo'));
    await settleWrites(tester);
    // The failure snackbar queues behind the dismissing undo snackbar.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Could not restore the option.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
