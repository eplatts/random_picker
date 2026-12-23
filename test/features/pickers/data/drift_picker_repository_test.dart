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

  group('categories', () {
    test('lists categories in creation order with picker counts', () async {
      final food = await repository.createCategory('Food');
      await repository.createCategory('Fun');
      final dinner = await repository.createPicker('Dinner');
      final lunch = await repository.createPicker('Lunch');
      await repository.createPicker('Uncategorized');
      await repository.setPickerCategory(dinner, food);
      await repository.setPickerCategory(lunch, food);

      final categories = await repository.watchCategories().first;

      expect(categories.map((c) => c.category.name), ['Food', 'Fun']);
      expect(categories.map((c) => c.pickerCount), [2, 0]);
      expect(categories.first.pickerIds, [dinner, lunch]);
      expect(categories.last.pickerIds, isEmpty);
    });

    test('createCategoryForPicker creates the category and files the picker',
        () async {
      final picker = await repository.createPicker('Dinner');

      final id = await repository.createCategoryForPicker('Food', picker);

      final category = (await repository.watchCategories().first).single;
      expect(category.category.id, id);
      expect(category.pickerIds, [picker]);
      final summary = (await repository.watchPickers().first).single;
      expect(summary.picker.categoryId, id);
    });

    test('createCategoryForPicker leaves no category behind on failure',
        () async {
      final picker = await repository.createPicker('Dinner');
      // Fail the filing step, after the category row has been inserted.
      await db.customStatement('''
        CREATE TRIGGER fail_assign BEFORE UPDATE OF category_id ON pickers
        BEGIN SELECT RAISE(ABORT, 'simulated failure'); END
      ''');

      await expectLater(
        repository.createCategoryForPicker('Food', picker),
        throwsA(isA<Object>()),
      );

      expect(await repository.watchCategories().first, isEmpty);
      expect(
        (await repository.watchPickers().first).single.picker.categoryId,
        isNull,
      );
    });

    test('renameCategory changes only the name', () async {
      final id = await repository.createCategory('Food');
      final picker = await repository.createPicker('Dinner');
      await repository.setPickerCategory(picker, id);

      await repository.renameCategory(id, 'Meals');

      final category = (await repository.watchCategories().first).single;
      expect(category.category.name, 'Meals');
      expect(category.pickerIds, [picker]);
    });

    test('setPickerCategory files and clears a picker', () async {
      final food = await repository.createCategory('Food');
      final picker = await repository.createPicker('Dinner');

      await repository.setPickerCategory(picker, food);
      var summary = (await repository.watchPickers().first).single;
      expect(summary.picker.categoryId, food);

      await repository.setPickerCategory(picker, null);
      summary = (await repository.watchPickers().first).single;
      expect(summary.picker.categoryId, isNull);
    });

    test('deleting a category keeps its pickers, uncategorized', () async {
      final food = await repository.createCategory('Food');
      final other = await repository.createCategory('Fun');
      final dinner = await repository.createPicker('Dinner');
      final games = await repository.createPicker('Games');
      await repository.addOption(dinner, 'Sushi');
      await repository.setPickerCategory(dinner, food);
      await repository.setPickerCategory(games, other);

      await repository.deleteCategory(food);

      final pickers = await repository.watchPickers().first;
      expect(pickers, hasLength(2));
      final kept = pickers.firstWhere((s) => s.picker.id == dinner);
      expect(kept.picker.categoryId, isNull);
      expect(kept.optionCount, 1);
      // Other categories are untouched.
      expect(
        pickers.firstWhere((s) => s.picker.id == games).picker.categoryId,
        other,
      );
      expect(
        (await repository.watchCategories().first).map((c) => c.category.id),
        [other],
      );
    });

    test('restoreCategory brings back the category and its pickers', () async {
      final food = await repository.createCategory('Food');
      final a = await repository.createPicker('A');
      final b = await repository.createPicker('B');
      await repository.setPickerCategory(a, food);
      await repository.setPickerCategory(b, food);
      final before = (await repository.watchCategories().first).single;
      await repository.deleteCategory(food);

      await repository.restoreCategory(before.category, before.pickerIds);

      final after = (await repository.watchCategories().first).single;
      expect(after, before); // same id, name, createdAt and pickers
      final pickers = await repository.watchPickers().first;
      expect(pickers.map((s) => s.picker.categoryId), [food, food]);
    });

    test('restoreCategory leaves pickers that moved on or were deleted',
        () async {
      final food = await repository.createCategory('Food');
      final fun = await repository.createCategory('Fun');
      final a = await repository.createPicker('A');
      final b = await repository.createPicker('B');
      final c = await repository.createPicker('C');
      for (final id in [a, b, c]) {
        await repository.setPickerCategory(id, food);
      }
      final before = (await repository.watchCategories().first)
          .firstWhere((s) => s.category.id == food);
      await repository.deleteCategory(food);
      await repository.setPickerCategory(b, fun); // refiled meanwhile
      await repository.deletePicker(c); // deleted meanwhile

      await repository.restoreCategory(before.category, before.pickerIds);

      final pickers = await repository.watchPickers().first;
      expect(
        {for (final s in pickers) s.picker.id: s.picker.categoryId},
        {a: food, b: fun},
      );
    });

    test('a duplicate stays in the original category', () async {
      final food = await repository.createCategory('Food');
      final dinner = await repository.createPicker('Dinner');
      await repository.setPickerCategory(dinner, food);

      final copyId = await repository.duplicatePicker(dinner);

      final copy = await repository.watchPicker(copyId).first;
      expect(copy!.picker.categoryId, food);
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
