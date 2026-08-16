import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/view_models/picker_detail_view_model.dart';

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

  test('emits null for a picker that does not exist', () async {
    final subscription =
        container.listen(pickerDetailsProvider(1), (_, _) {});
    addTearDown(subscription.close);

    final details = await container.read(pickerDetailsProvider(1).future);
    expect(details, isNull);
  });

  test('emits the picker with its options', () async {
    final repository = container.read(pickerRepositoryProvider);
    final pickerId = await repository.createPicker('Dinner spots');
    await repository.addOption(pickerId, 'Sushi');

    final subscription =
        container.listen(pickerDetailsProvider(pickerId), (_, _) {});
    addTearDown(subscription.close);

    final details =
        await container.read(pickerDetailsProvider(pickerId).future);
    expect(details!.picker.name, 'Dinner spots');
    expect(details.options.single.label, 'Sushi');
  });

  group('PickerDetailViewModel', () {
    test('addOption trims the label before saving', () async {
      final repository = container.read(pickerRepositoryProvider);
      final pickerId = await repository.createPicker('Dinner spots');

      final subscription =
          container.listen(pickerDetailsProvider(pickerId), (_, _) {});
      addTearDown(subscription.close);
      await container.read(pickerDetailsProvider(pickerId).future);

      final viewModel = container.read(pickerDetailViewModelProvider);
      await viewModel.addOption(pickerId, '  Sushi  ');

      await _waitUntil(() {
        final details =
            container.read(pickerDetailsProvider(pickerId)).value;
        return details?.options.length == 1;
      });
      final details = container.read(pickerDetailsProvider(pickerId)).value!;
      expect(details.options.single.label, 'Sushi');
    });

    test('renameOption trims the new label before saving', () async {
      final repository = container.read(pickerRepositoryProvider);
      final pickerId = await repository.createPicker('Dinner spots');
      final optionId = await repository.addOption(pickerId, 'Old label');

      final subscription =
          container.listen(pickerDetailsProvider(pickerId), (_, _) {});
      addTearDown(subscription.close);
      await container.read(pickerDetailsProvider(pickerId).future);

      final viewModel = container.read(pickerDetailViewModelProvider);
      await viewModel.renameOption(optionId, '  New label  ');

      await _waitUntil(() {
        final details =
            container.read(pickerDetailsProvider(pickerId)).value;
        return details != null &&
            details.options.length == 1 &&
            details.options.single.label == 'New label';
      });
    });

    test('deleteOption removes the option', () async {
      final repository = container.read(pickerRepositoryProvider);
      final pickerId = await repository.createPicker('Dinner spots');
      final optionId = await repository.addOption(pickerId, 'Sushi');

      final subscription =
          container.listen(pickerDetailsProvider(pickerId), (_, _) {});
      addTearDown(subscription.close);
      await _waitUntil(() {
        final details =
            container.read(pickerDetailsProvider(pickerId)).value;
        return details?.options.isNotEmpty ?? false;
      });

      final viewModel = container.read(pickerDetailViewModelProvider);
      await viewModel.deleteOption(optionId);

      await _waitUntil(() {
        final details =
            container.read(pickerDetailsProvider(pickerId)).value;
        return details?.options.isEmpty ?? false;
      });
    });

    test('validateLabel rejects an empty label', () {
      final viewModel = container.read(pickerDetailViewModelProvider);
      expect(viewModel.validateLabel(''), isNotNull);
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
