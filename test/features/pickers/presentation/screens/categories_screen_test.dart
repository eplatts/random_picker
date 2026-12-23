import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/categories_screen.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late PickerRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    repository = container.read(pickerRepositoryProvider);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: CategoriesScreen()),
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
    await tester.pumpAndSettle();
  }

  /// Seeds Food (with [pickers] pickers named Picker 1..n) and returns its id.
  Future<int> seedFood(WidgetTester tester, {int pickers = 0}) async {
    final id = await tester.runAsync(() async {
      final food = await repository.createCategory('Food');
      for (var i = 1; i <= pickers; i++) {
        final picker = await repository.createPicker('Picker $i');
        await repository.setPickerCategory(picker, food);
      }
      return food;
    });
    return id!;
  }

  Future<void> openMenuAndChoose(WidgetTester tester, String action) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  testWidgets('shows an empty state with no categories', (tester) async {
    await pumpScreen(tester);

    expect(find.text('No categories yet'), findsOneWidget);
  });

  testWidgets('lists categories with their picker counts', (tester) async {
    await seedFood(tester, pickers: 2);
    await tester.runAsync(() => repository.createCategory('Fun'));
    await pumpScreen(tester);

    expect(find.text('Food'), findsOneWidget);
    expect(find.text('2 pickers'), findsOneWidget);
    expect(find.text('Fun'), findsOneWidget);
    expect(find.text('0 pickers'), findsOneWidget);
  });

  testWidgets('creates a category', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('New category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Weekend');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await settleWrites(tester);

    expect(find.text('Weekend'), findsOneWidget);
    expect(find.text('No categories yet'), findsNothing);
  });

  testWidgets('blocks an empty category name', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('New category'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsOneWidget);
  });

  testWidgets('renames a category', (tester) async {
    await seedFood(tester);
    await pumpScreen(tester);

    await openMenuAndChoose(tester, 'Rename');
    await tester.enterText(find.byType(TextFormField), 'Meals');
    await tester.runAsync(() async {
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await settleWrites(tester);

    expect(find.text('Meals'), findsOneWidget);
    expect(find.text('Food'), findsNothing);
  });

  group('delete', () {
    testWidgets('confirmation states how many pickers are affected', (
      tester,
    ) async {
      await seedFood(tester, pickers: 3);
      await pumpScreen(tester);

      await openMenuAndChoose(tester, 'Delete');

      expect(find.text('Delete category?'), findsOneWidget);
      expect(
        find.text(
          '"Food" will be deleted. 3 pickers will become uncategorized. '
          'They will not be deleted.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('cancelling keeps the category', (tester) async {
      await seedFood(tester, pickers: 1);
      await pumpScreen(tester);

      await openMenuAndChoose(tester, 'Delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Deleted "Food"'), findsNothing);
    });

    testWidgets('deleting keeps the pickers, uncategorized', (tester) async {
      await seedFood(tester, pickers: 2);
      await pumpScreen(tester);

      await openMenuAndChoose(tester, 'Delete');
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await settleWrites(tester);

      expect(find.text('No categories yet'), findsOneWidget);
      expect(find.text('Deleted "Food"'), findsOneWidget);
      final pickers = await tester.runAsync(
        () => repository.watchPickers().first,
      );
      expect(pickers, hasLength(2));
      expect(pickers!.every((s) => s.picker.categoryId == null), isTrue);

      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('Undo restores the category and its pickers', (tester) async {
      final food = await seedFood(tester, pickers: 2);
      await pumpScreen(tester);

      await openMenuAndChoose(tester, 'Delete');
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await settleWrites(tester);

      await tester.runAsync(() async {
        await tester.tap(find.text('Undo'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await settleWrites(tester);

      expect(find.text('Food'), findsOneWidget);
      expect(find.text('2 pickers'), findsOneWidget);
      final pickers = await tester.runAsync(
        () => repository.watchPickers().first,
      );
      expect(pickers!.map((s) => s.picker.categoryId), [food, food]);

      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
