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

  testWidgets('shows the empty state when there are no pickers',
      (tester) async {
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
}
