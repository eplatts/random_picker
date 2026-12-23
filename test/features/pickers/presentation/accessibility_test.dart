import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/app/theme/app_theme.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/screens/home_screen.dart';
import 'package:random_picker/features/pickers/presentation/screens/picker_detail_screen.dart';

/// Automated checks for the DESIGN.md accessibility checklist.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late int pickerId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    ThemeData? theme,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  Future<void> seed(WidgetTester tester) async {
    await tester.runAsync(() async {
      final repository = container.read(pickerRepositoryProvider);
      pickerId = await repository.createPicker('Dinner spots');
      await repository.addOption(pickerId, 'Sushi');
      await repository.addOption(pickerId, 'Tacos');
    });
  }

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    group('$name theme', () {
      testWidgets('home screen meets the guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        await seed(tester);
        await pump(tester, const HomeScreen(), theme: theme);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });

      testWidgets('detail screen meets the guidelines with a result', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await seed(tester);
        await pump(
          tester,
          PickerDetailScreen(pickerId: pickerId),
          theme: theme,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Pick'));
        await tester.pump();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    });
  }

  testWidgets('detail screen survives 2x font scaling', (tester) async {
    await seed(tester);
    await pump(tester, PickerDetailScreen(pickerId: pickerId), textScale: 2);
    await tester.tap(find.widgetWithText(FilledButton, 'Pick'));
    await tester.pump();

    expect(find.text('Result'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home screen survives 2x font scaling', (tester) async {
    await seed(tester);
    await pump(tester, const HomeScreen(), textScale: 2);

    expect(find.text('Dinner spots'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
