import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/picker_detail_screen.dart';
import 'package:random_picker/features/pickers/presentation/view_models/pick_result_view_model.dart';

/// Always picks the option at [index], so results are predictable.
class _FixedRandom implements Random {
  _FixedRandom(this.index);

  int index;

  @override
  int nextInt(int max) => index;

  @override
  bool nextBool() => throw UnimplementedError();

  @override
  double nextDouble() => throw UnimplementedError();
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late PickerRepository repository;
  late int pickerId;
  late _FixedRandom random;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    random = _FixedRandom(0);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        randomProvider.overrideWithValue(random),
      ],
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

  testWidgets('shows the empty state when there are no options', (
    tester,
  ) async {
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
    testWidgets('removes the option immediately and shows an undo snackbar', (
      tester,
    ) async {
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

  group('search', () {
    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
          for (final label in ['Sushi', 'Tacos', 'Pizza']) {
            await repository.addOption(pickerId, label);
          }
        });

    Future<void> search(WidgetTester tester, String text) async {
      await tester.tap(find.byTooltip('Search options'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
    }

    testWidgets('filters the option list as you type', (tester) async {
      await seed(tester);
      await pumpDetailScreen(tester);

      await search(tester, 'tac');

      expect(find.text('Tacos'), findsOneWidget);
      expect(find.text('Sushi'), findsNothing);
      expect(find.text('Pizza'), findsNothing);
    });

    testWidgets('shows a no-matches message', (tester) async {
      await seed(tester);
      await pumpDetailScreen(tester);

      await search(tester, 'zzz');

      expect(find.text('No matches for "zzz"'), findsOneWidget);
    });

    testWidgets('system back closes search first and stays on the picker', (
      tester,
    ) async {
      await seed(tester);
      await pumpDetailScreen(tester);
      await search(tester, 'tac');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Dinner spots'), findsOneWidget); // app bar title
      expect(find.text('Sushi'), findsOneWidget);
      expect(find.text('Tacos'), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
    });

    testWidgets('adding an option closes search so it cannot be hidden', (
      tester,
    ) async {
      await seed(tester);
      await pumpDetailScreen(tester);
      await search(tester, 'tac');
      expect(find.text('Sushi'), findsNothing);

      await tester.tap(find.byTooltip('Add option'));
      await tester.pumpAndSettle();

      expect(find.text('Sushi'), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
      expect(find.byTooltip('Search options'), findsOneWidget);
    });

    testWidgets('closing search restores the full list', (tester) async {
      await seed(tester);
      await pumpDetailScreen(tester);
      await search(tester, 'tac');

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();

      expect(find.text('Sushi'), findsOneWidget);
      expect(find.text('Tacos'), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
    });

    testWidgets('picking still draws from every option, not just matches', (
      tester,
    ) async {
      await seed(tester);
      await pumpDetailScreen(tester);
      await search(tester, 'tac');
      random.index = 2; // Pizza, which the filter hides.

      await tester.tap(find.widgetWithText(FilledButton, 'Pick'));
      await tester.pump();

      expect(find.text('Result'), findsOneWidget);
      expect(find.text('Pizza'), findsOneWidget);
    });
  });

  group('pick', () {
    Future<void> seedOptions(WidgetTester tester, List<String> labels) =>
        tester.runAsync(() async {
          for (final label in labels) {
            await repository.addOption(pickerId, label);
          }
        });

    Future<void> tapPick(WidgetTester tester, String label) async {
      await tester.tap(find.widgetWithText(FilledButton, label));
      await tester.pump();
    }

    testWidgets('is disabled with guidance when there are no options', (
      tester,
    ) async {
      await pumpDetailScreen(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pick'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Add at least 2 options to pick.'), findsOneWidget);
    });

    testWidgets('is disabled with guidance when there is one option', (
      tester,
    ) async {
      await seedOptions(tester, ['Sushi']);
      await pumpDetailScreen(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pick'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Add at least 2 options to pick.'), findsOneWidget);
    });

    testWidgets('is enabled with two options and shows no guidance', (
      tester,
    ) async {
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pick'),
      );
      expect(button.onPressed, isNotNull);
      expect(find.text('Add at least 2 options to pick.'), findsNothing);
      expect(find.text('Result'), findsNothing);
    });

    testWidgets('shows the picked option prominently', (tester) async {
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);
      random.index = 1;

      await tapPick(tester, 'Pick');

      expect(find.text('Result'), findsOneWidget);
      // Once in the result card, once in the options list.
      expect(find.text('Tacos'), findsNWidgets(2));
      expect(find.text('Sushi'), findsOneWidget);
    });

    testWidgets('can pick again, replacing the result', (tester) async {
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);

      random.index = 0;
      await tapPick(tester, 'Pick');
      expect(find.text('Sushi'), findsNWidgets(2));

      random.index = 1;
      await tapPick(tester, 'Pick again');
      expect(find.text('Tacos'), findsNWidgets(2));
      expect(find.text('Sushi'), findsOneWidget);
    });

    testWidgets('exposes the result to screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);
      random.index = 1;

      await tapPick(tester, 'Pick');

      expect(find.bySemanticsLabel('Result: Tacos'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('announces the result, even when it repeats', (tester) async {
      final announcements = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
            message,
          ) async {
            announcements.add(message);
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              null,
            ),
      );
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);
      random.index = 1;

      await tapPick(tester, 'Pick');
      await tapPick(tester, 'Pick again');

      final texts = announcements.map((m) => m.toString()).toList();
      expect(texts.where((t) => t.contains('Result: Tacos')), hasLength(2));
    });

    testWidgets('clears the result when the picked option is deleted', (
      tester,
    ) async {
      await seedOptions(tester, ['Sushi', 'Tacos']);
      await pumpDetailScreen(tester);
      random.index = 0;
      await tapPick(tester, 'Pick');
      expect(find.text('Result'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Delete'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      expect(find.text('Result'), findsNothing);
      // Disabled again: only one option is left.
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Pick again'),
      );
      expect(button.onPressed, isNull);

      // Flush the delete snackbar's auto-dismiss timer before teardown.
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
