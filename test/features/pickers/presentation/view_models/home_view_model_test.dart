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
      () => container.read(pickerSummariesProvider).value?.isNotEmpty ?? false,
    );

    final summary = container.read(pickerSummariesProvider).value!.single;
    expect(summary.picker.name, 'Dinner spots');
    expect(summary.optionCount, 1);
  });

  group('HomeViewModel', () {
    test('createPicker trims the name before saving', () async {
      final subscription = container.listen(pickerSummariesProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(pickerSummariesProvider.future);

      final viewModel = container.read(homeViewModelProvider);
      await viewModel.createPicker('  Chores  ');

      await _waitUntil(
        () =>
            container.read(pickerSummariesProvider).value?.isNotEmpty ?? false,
      );
      final summary = container.read(pickerSummariesProvider).value!.single;
      expect(summary.picker.name, 'Chores');
    });

    test('renamePicker trims the new name before saving', () async {
      final subscription = container.listen(pickerSummariesProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(pickerSummariesProvider.future);

      final repository = container.read(pickerRepositoryProvider);
      final id = await repository.createPicker('Old name');

      final viewModel = container.read(homeViewModelProvider);
      await viewModel.renamePicker(id, '  New name  ');

      await _waitUntil(() {
        final summaries = container.read(pickerSummariesProvider).value;
        return summaries?.length == 1 &&
            summaries!.single.picker.name == 'New name';
      });
    });

    test('deletePicker removes the picker', () async {
      final subscription = container.listen(pickerSummariesProvider, (_, _) {});
      addTearDown(subscription.close);
      await container.read(pickerSummariesProvider.future);

      final repository = container.read(pickerRepositoryProvider);
      final id = await repository.createPicker('Temporary');
      await _waitUntil(
        () =>
            container.read(pickerSummariesProvider).value?.isNotEmpty ?? false,
      );

      final viewModel = container.read(homeViewModelProvider);
      await viewModel.deletePicker(id);

      await _waitUntil(
        () => container.read(pickerSummariesProvider).value?.isEmpty ?? false,
      );
    });

    test('setFavorite toggles a picker and reorders the list', () async {
      final repository = container.read(pickerRepositoryProvider);
      await repository.createPicker('A');
      final b = await repository.createPicker('B');
      final viewModel = container.read(homeViewModelProvider);

      await viewModel.setFavorite(b, isFavorite: true);
      var names = (await repository.watchPickers().first)
          .map((s) => s.picker.name)
          .toList();
      expect(names, ['B', 'A']);

      await viewModel.setFavorite(b, isFavorite: false);
      names = (await repository.watchPickers().first)
          .map((s) => s.picker.name)
          .toList();
      expect(names, ['A', 'B']);
    });

    test('duplicatePicker copies the picker via the repository', () async {
      final repository = container.read(pickerRepositoryProvider);
      final id = await repository.createPicker('Dinner');
      await repository.addOption(id, 'Sushi');

      await container.read(homeViewModelProvider).duplicatePicker(id);

      final summaries = await repository.watchPickers().first;
      expect(summaries.map((s) => s.picker.name), ['Dinner', 'Dinner copy']);
      expect(summaries.map((s) => s.optionCount), [1, 1]);
    });

    test('validateName rejects an empty name', () {
      final viewModel = container.read(homeViewModelProvider);
      expect(viewModel.validateName(''), isNotNull);
    });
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
