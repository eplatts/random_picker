import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/view_models/home_view_model.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('emits an empty list when no pickers exist', () async {
    // Riverpod pauses providers that have no listeners, so subscribe
    // before awaiting the first value.
    final subscription = container.listen(pickerSummariesProvider, (_, _) {});
    addTearDown(subscription.close);

    final summaries = await container.read(pickerSummariesProvider.future);
    expect(summaries, isEmpty);
  });

  test('re-emits when a picker is added', () async {
    // Keep the provider alive across emissions.
    final subscription = container.listen(pickerSummariesProvider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(pickerSummariesProvider.future);

    final repository = container.read(pickerRepositoryProvider);
    final id = await repository.createPicker('Dinner spots');
    await repository.addOption(id, 'Sushi');

    await _waitUntil(
      () =>
          container.read(pickerSummariesProvider).value?.isNotEmpty ?? false,
    );

    final summary = container.read(pickerSummariesProvider).value!.single;
    expect(summary.picker.name, 'Dinner spots');
    expect(summary.optionCount, 1);
  });
}

/// Polls until [condition] holds, failing the test after a short timeout.
Future<void> _waitUntil(bool Function() condition) async {
  for (var i = 0; i < 100; i++) {
    if (condition()) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Condition not met within timeout');
}
