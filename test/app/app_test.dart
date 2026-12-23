import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/app/app.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';

void main() {
  testWidgets('app starts and shows the home screen', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RandomPickerApp(),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    expect(find.text('Random Picker'), findsOneWidget);
    expect(find.text('No pickers yet'), findsOneWidget);
  });

  testWidgets('leaving Home during a search resets it', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.runAsync(() async {
      final repository = container.read(pickerRepositoryProvider);
      await repository.createPicker('Dinner spots');
      await repository.createPicker('Movies');
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RandomPickerApp(),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Search pickers'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'dinner');
    await tester.pump();
    expect(find.text('Movies'), findsNothing);

    await tester.tap(find.text('Dinner spots'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Random Picker'), findsOneWidget);
    expect(find.text('Dinner spots'), findsOneWidget);
    expect(find.text('Movies'), findsOneWidget);
  });

  testWidgets('Manage categories opens the categories screen and returns', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RandomPickerApp(),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Manage categories'));
    await tester.pumpAndSettle();
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('No categories yet'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Random Picker'), findsOneWidget);
  });

  testWidgets('tapping a picker navigates to its detail screen',
      (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    await tester.runAsync(() async {
      final repository = container.read(pickerRepositoryProvider);
      final pickerId = await repository.createPicker('Dinner spots');
      await repository.addOption(pickerId, 'Sushi');
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RandomPickerApp(),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();

    await tester.tap(find.text('Dinner spots'));
    await tester.pumpAndSettle();

    expect(find.text('Sushi'), findsOneWidget);
  });
}
