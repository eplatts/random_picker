import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';

void main() {
  late AppDatabase db;
  late DriftPickerRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftPickerRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('pickers', () {
    test('createPicker stores a picker with no options', () async {
      final id = await repository.createPicker('Dinner spots');

      final summaries = await repository.watchPickers().first;
      expect(summaries, hasLength(1));
      expect(summaries.single.picker.id, id);
      expect(summaries.single.picker.name, 'Dinner spots');
      expect(summaries.single.optionCount, 0);
    });

    test('watchPickers reports the option count per picker', () async {
      final chores = await repository.createPicker('Chores');
      final movies = await repository.createPicker('Movies');
      await repository.addOption(chores, 'Dishes');
      await repository.addOption(chores, 'Vacuum');
      await repository.addOption(movies, 'Alien');

      final summaries = await repository.watchPickers().first;
      final byName = {
        for (final s in summaries) s.picker.name: s.optionCount,
      };
      expect(byName, {'Chores': 2, 'Movies': 1});
    });

    test('renamePicker updates the name', () async {
      final id = await repository.createPicker('Wrokouts');

      await repository.renamePicker(id, 'Workouts');

      final details = await repository.watchPicker(id).first;
      expect(details?.picker.name, 'Workouts');
    });

    test('deletePicker removes the picker', () async {
      final id = await repository.createPicker('Games');

      await repository.deletePicker(id);

      expect(await repository.watchPickers().first, isEmpty);
      expect(await repository.watchPicker(id).first, isNull);
    });

    test('deletePicker cascades to its options', () async {
      final id = await repository.createPicker('Chores');
      await repository.addOption(id, 'Dishes');
      await repository.addOption(id, 'Vacuum');

      await repository.deletePicker(id);

      final orphans = await db.select(db.pickerOptions).get();
      expect(orphans, isEmpty);
    });

    test('watchPicker emits null for an unknown id', () async {
      expect(await repository.watchPicker(999).first, isNull);
    });
  });

  group('options', () {
    test('addOption appears in the picker details in insertion order',
        () async {
      final id = await repository.createPicker('Taekwondo forms');
      await repository.addOption(id, 'Taegeuk 1');
      await repository.addOption(id, 'Taegeuk 2');

      final details = await repository.watchPicker(id).first;
      expect(
        details?.options.map((o) => o.label),
        ['Taegeuk 1', 'Taegeuk 2'],
      );
    });

    test('renameOption updates the label', () async {
      final id = await repository.createPicker('Movies');
      final optionId = await repository.addOption(id, 'Alein');

      await repository.renameOption(optionId, 'Alien');

      final details = await repository.watchPicker(id).first;
      expect(details?.options.single.label, 'Alien');
    });

    test('deleteOption removes only that option', () async {
      final id = await repository.createPicker('Movies');
      final keep = await repository.addOption(id, 'Alien');
      final remove = await repository.addOption(id, 'Gigli');

      await repository.deleteOption(remove);

      final details = await repository.watchPicker(id).first;
      expect(details?.options.map((o) => o.id), [keep]);
    });

    test('options do not leak between pickers', () async {
      final chores = await repository.createPicker('Chores');
      final movies = await repository.createPicker('Movies');
      await repository.addOption(chores, 'Dishes');
      await repository.addOption(movies, 'Alien');

      final choreDetails = await repository.watchPicker(chores).first;
      expect(choreDetails?.options.map((o) => o.label), ['Dishes']);
    });
  });
}
