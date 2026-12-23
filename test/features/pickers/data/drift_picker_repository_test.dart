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
      final byName = {for (final s in summaries) s.picker.name: s.optionCount};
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

  group('favorites', () {
    Future<List<String>> names() async =>
        (await repository.watchPickers().first)
            .map((s) => s.picker.name)
            .toList();

    test('pickers start as not favorite', () async {
      await repository.createPicker('Dinner');

      final summary = (await repository.watchPickers().first).single;

      expect(summary.picker.isFavorite, isFalse);
    });

    test('a favorite is listed before non-favorites', () async {
      await repository.createPicker('A');
      await repository.createPicker('B');
      final c = await repository.createPicker('C');

      await repository.setFavorite(c, isFavorite: true);

      expect(await names(), ['C', 'A', 'B']);
    });

    test('each group keeps creation order', () async {
      final a = await repository.createPicker('A');
      await repository.createPicker('B');
      final c = await repository.createPicker('C');
      await repository.createPicker('D');

      await repository.setFavorite(c, isFavorite: true);
      await repository.setFavorite(a, isFavorite: true);

      expect(await names(), ['A', 'C', 'B', 'D']);
    });

    test('unfavoriting restores the original position', () async {
      await repository.createPicker('A');
      final b = await repository.createPicker('B');
      await repository.setFavorite(b, isFavorite: true);

      await repository.setFavorite(b, isFavorite: false);

      expect(await names(), ['A', 'B']);
    });

    test('favoriting does not touch other pickers or options', () async {
      final a = await repository.createPicker('A');
      await repository.addOption(a, 'One');
      final b = await repository.createPicker('B');

      await repository.setFavorite(b, isFavorite: true);

      final summaries = await repository.watchPickers().first;
      expect(
        summaries.firstWhere((s) => s.picker.id == a).picker.isFavorite,
        isFalse,
      );
      expect(summaries.firstWhere((s) => s.picker.id == a).optionCount, 1);
    });

    test('a duplicate of a favorite is not a favorite', () async {
      final id = await repository.createPicker('Dinner');
      await repository.setFavorite(id, isFavorite: true);

      final copyId = await repository.duplicatePicker(id);

      final copy = await repository.watchPicker(copyId).first;
      expect(copy!.picker.isFavorite, isFalse);
    });
  });

  group('duplicatePicker', () {
    test('copies the picker with its options in order', () async {
      final id = await repository.createPicker('Dinner');
      await repository.addOption(id, 'Sushi');
      await repository.addOption(id, 'Tacos');
      await repository.addOption(id, 'Pizza');

      final copyId = await repository.duplicatePicker(id);

      expect(copyId, isNot(id));
      final copy = await repository.watchPicker(copyId).first;
      expect(copy!.picker.name, 'Dinner copy');
      expect(copy.options.map((o) => o.label), ['Sushi', 'Tacos', 'Pizza']);
      expect(copy.options.every((o) => o.pickerId == copyId), isTrue);
    });

    test('leaves the original untouched and independent', () async {
      final id = await repository.createPicker('Dinner');
      await repository.addOption(id, 'Sushi');

      final copyId = await repository.duplicatePicker(id);
      await repository.addOption(copyId, 'Tacos');

      final original = await repository.watchPicker(id).first;
      expect(original!.picker.name, 'Dinner');
      expect(original.options.map((o) => o.label), ['Sushi']);
    });

    test('numbers repeated copies', () async {
      final id = await repository.createPicker('Dinner');

      final first = await repository.duplicatePicker(id);
      final second = await repository.duplicatePicker(id);

      expect(
        (await repository.watchPicker(first).first)!.picker.name,
        'Dinner copy',
      );
      expect(
        (await repository.watchPicker(second).first)!.picker.name,
        'Dinner copy 2',
      );
    });

    test('an empty picker duplicates to an empty picker', () async {
      final id = await repository.createPicker('Empty');

      final copyId = await repository.duplicatePicker(id);

      expect((await repository.watchPicker(copyId).first)!.options, isEmpty);
    });

    test('a failure partway through rolls the whole copy back', () async {
      final id = await repository.createPicker('Dinner');
      await repository.addOption(id, 'Sushi');
      await repository.addOption(id, 'Tacos');
      // Fail when the second option is copied, i.e. after the copy picker
      // and its first option have already been written.
      await db.customStatement('''
        CREATE TRIGGER fail_copy BEFORE INSERT ON picker_options
        WHEN NEW.label = 'Tacos' AND NEW.picker_id <> $id
        BEGIN SELECT RAISE(ABORT, 'simulated failure'); END
      ''');

      await expectLater(repository.duplicatePicker(id), throwsA(isA<Object>()));

      final summaries = await repository.watchPickers().first;
      expect(summaries, hasLength(1));
      expect(summaries.single.picker.name, 'Dinner');
      expect(summaries.single.optionCount, 2);
    });

    test('an unknown id throws and writes nothing', () async {
      await repository.createPicker('Dinner');

      await expectLater(
        repository.duplicatePicker(999),
        throwsA(isA<StateError>()),
      );

      expect(await repository.watchPickers().first, hasLength(1));
    });
  });

  group('options', () {
    test(
      'addOption appears in the picker details in insertion order',
      () async {
        final id = await repository.createPicker('Taekwondo forms');
        await repository.addOption(id, 'Taegeuk 1');
        await repository.addOption(id, 'Taegeuk 2');

        final details = await repository.watchPicker(id).first;
        expect(details?.options.map((o) => o.label), [
          'Taegeuk 1',
          'Taegeuk 2',
        ]);
      },
    );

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
