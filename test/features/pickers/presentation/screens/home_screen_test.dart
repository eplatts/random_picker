import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/home_screen.dart';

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

  Future<void> pumpHomeScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    // Let the database stream deliver its first event, then rebuild.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('shows the empty state when there are no pickers', (
    tester,
  ) async {
    await pumpHomeScreen(tester);

    expect(find.text('No pickers yet'), findsOneWidget);
  });

  testWidgets('lists pickers with their option counts', (tester) async {
    await tester.runAsync(() async {
      final dinner = await repository.createPicker('Dinner spots');
      await repository.addOption(dinner, 'Sushi');
      await repository.addOption(dinner, 'Tacos');
      await repository.createPicker('Movies');
    });

    await pumpHomeScreen(tester);

    expect(find.text('Dinner spots'), findsOneWidget);
    expect(find.text('2 options'), findsOneWidget);
    expect(find.text('Movies'), findsOneWidget);
    expect(find.text('0 options'), findsOneWidget);
    expect(find.text('No pickers yet'), findsNothing);
  });

  testWidgets('updates live when a picker is added', (tester) async {
    await pumpHomeScreen(tester);
    expect(find.text('No pickers yet'), findsOneWidget);

    await tester.runAsync(() async {
      await repository.createPicker('Chores');
      // Give the stream time to deliver the new emission.
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(find.text('Chores'), findsOneWidget);
    expect(find.text('No pickers yet'), findsNothing);
  });

  group('create', () {
    testWidgets('shows a validation error for an empty name', (tester) async {
      await pumpHomeScreen(tester);

      await tester.tap(find.byTooltip('New picker'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await tester.pump();

      expect(find.text('Enter a name'), findsOneWidget);
    });

    testWidgets('adds a picker that appears in the list', (tester) async {
      await pumpHomeScreen(tester);

      await tester.tap(find.byTooltip('New picker'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Board games');
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Create'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Board games'), findsOneWidget);
    });
  });

  group('rename', () {
    testWidgets('updates the name shown in the list', (tester) async {
      await tester.runAsync(() => repository.createPicker('Old name'));
      await pumpHomeScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Old name'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'New name');
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('New name'), findsOneWidget);
      expect(find.text('Old name'), findsNothing);
    });
  });

  group('search', () {
    Future<void> seedAndSearch(WidgetTester tester, String text) async {
      await tester.runAsync(() async {
        await repository.createPicker('Dinner spots');
        await repository.createPicker('Movies');
      });
      await pumpHomeScreen(tester);
      await tester.tap(find.byTooltip('Search pickers'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
    }

    testWidgets('filters pickers by name, ignoring case', (tester) async {
      await seedAndSearch(tester, 'DINNER');

      expect(find.text('Dinner spots'), findsOneWidget);
      expect(find.text('Movies'), findsNothing);
    });

    testWidgets('shows a no-matches message, not the empty state', (
      tester,
    ) async {
      await seedAndSearch(tester, 'zzz');

      expect(find.text('No matches for "zzz"'), findsOneWidget);
      expect(find.text('No pickers yet'), findsNothing);
    });

    testWidgets('system back closes search first and stays on Home', (
      tester,
    ) async {
      await seedAndSearch(tester, 'dinner');
      expect(find.text('Movies'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Random Picker'), findsOneWidget);
      expect(find.text('Dinner spots'), findsOneWidget);
      expect(find.text('Movies'), findsOneWidget);
    });

    testWidgets('adding a picker closes search so it cannot be hidden', (
      tester,
    ) async {
      await seedAndSearch(tester, 'dinner');

      await tester.tap(find.byTooltip('New picker'));
      await tester.pumpAndSettle();

      expect(find.text('Random Picker'), findsOneWidget);
      expect(find.text('Movies'), findsOneWidget);
      expect(find.byTooltip('Search pickers'), findsOneWidget);
    });

    testWidgets('closing search restores the full list', (tester) async {
      await seedAndSearch(tester, 'dinner');

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();

      expect(find.text('Dinner spots'), findsOneWidget);
      expect(find.text('Movies'), findsOneWidget);
      expect(find.text('Random Picker'), findsOneWidget);
    });
  });

  group('favorites', () {
    testWidgets('tapping the star moves the picker to the top', (tester) async {
      await tester.runAsync(() async {
        await repository.createPicker('Alpha');
        await repository.createPicker('Beta');
      });
      await pumpHomeScreen(tester);
      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Beta')).dy),
      );

      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Add Beta to favorites'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Beta')).dy,
        lessThan(tester.getTopLeft(find.text('Alpha')).dy),
      );
    });

    testWidgets('a favorite shows a filled star with a remove tooltip', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final id = await repository.createPicker('Alpha');
        await repository.setFavorite(id, isFavorite: true);
      });
      await pumpHomeScreen(tester);

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNothing);
      expect(find.byTooltip('Remove Alpha from favorites'), findsOneWidget);
    });

    testWidgets('tapping a favorite again removes it', (tester) async {
      await tester.runAsync(() async {
        await repository.createPicker('Alpha');
        final beta = await repository.createPicker('Beta');
        await repository.setFavorite(beta, isFavorite: true);
      });
      await pumpHomeScreen(tester);

      await tester.runAsync(() async {
        await tester.tap(find.byTooltip('Remove Beta from favorites'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Beta')).dy),
      );
    });

    testWidgets('search keeps favorites first among the matches', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await repository.createPicker('Dinner one');
        final two = await repository.createPicker('Dinner two');
        await repository.createPicker('Movies');
        await repository.setFavorite(two, isFavorite: true);
      });
      await pumpHomeScreen(tester);

      await tester.tap(find.byTooltip('Search pickers'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'dinner');
      await tester.pump();

      expect(find.text('Movies'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Dinner two')).dy,
        lessThan(tester.getTopLeft(find.text('Dinner one')).dy),
      );
    });
  });

  group('duplicate', () {
    testWidgets('adds a copy next to the original and confirms', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final id = await repository.createPicker('Dinner');
        await repository.addOption(id, 'Sushi');
      });
      await pumpHomeScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Duplicate'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Dinner copy'), findsOneWidget);
      expect(find.text('1 option'), findsNWidgets(2));
      expect(find.text('Duplicated "Dinner"'), findsOneWidget);
    });
  });

  group('delete', () {
    testWidgets('removes the picker after confirmation', (tester) async {
      await tester.runAsync(() => repository.createPicker('Temporary'));
      await pumpHomeScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete picker?'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Temporary'), findsNothing);
      expect(find.text('No pickers yet'), findsOneWidget);
    });

    testWidgets('keeps the picker when cancelled', (tester) async {
      await tester.runAsync(() => repository.createPicker('Temporary'));
      await pumpHomeScreen(tester);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Temporary'), findsOneWidget);
    });
  });
}
