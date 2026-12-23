import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/app/app.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/presentation/view_models/theme_mode_view_model.dart';

void main() {
  testWidgets('choosing Dark switches the whole app to the dark theme',
      (tester) async {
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

    await tester.tap(find.byTooltip('Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeViewModelProvider), AppThemeMode.dark);
    final context = tester.element(find.text('No pickers yet'));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
