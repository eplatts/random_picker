import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/category.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/picker.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/category_view_model.dart';

CategorySummary _summary(String name, int count) => CategorySummary(
      category: Category(id: 1, name: name, createdAt: DateTime(2026)),
      pickerIds: List.generate(count, (i) => i + 1),
    );

PickerSummary _picker(int id, int? categoryId) => PickerSummary(
      picker: Picker(
        id: id,
        name: 'P$id',
        createdAt: DateTime(2026),
        categoryId: categoryId,
      ),
      optionCount: 0,
    );

void main() {
  group('deleteCategoryMessage', () {
    test('says how many pickers are affected and that they are kept', () {
      expect(
        deleteCategoryMessage(_summary('Food', 3)),
        '"Food" will be deleted. 3 pickers will become uncategorized. '
        'They will not be deleted.',
      );
    });

    test('uses the singular for one picker', () {
      expect(
        deleteCategoryMessage(_summary('Food', 1)),
        '"Food" will be deleted. 1 picker will become uncategorized. '
        'It will not be deleted.',
      );
    });

    test('says so when the category is empty', () {
      expect(
        deleteCategoryMessage(_summary('Food', 0)),
        '"Food" will be deleted. No pickers are in it.',
      );
    });
  });

  group('filterByCategory', () {
    final pickers = [_picker(1, 10), _picker(2, null), _picker(3, 10)];

    test('null keeps every picker', () {
      expect(filterByCategory(pickers, null), pickers);
    });

    test('keeps only the pickers in the category, in order', () {
      expect(filterByCategory(pickers, 10).map((s) => s.picker.id), [1, 3]);
      expect(filterByCategory(pickers, 99), isEmpty);
    });
  });

  group('CategoryViewModel', () {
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

    test('validateName follows the shared label rules', () {
      final viewModel = container.read(categoryViewModelProvider);
      expect(viewModel.validateName(''), isNotNull);
      expect(viewModel.validateName('   '), isNotNull);
      expect(viewModel.validateName('a' * 51), isNotNull);
      expect(viewModel.validateName('Food'), isNull);
    });

    test('createCategory trims the name', () async {
      final viewModel = container.read(categoryViewModelProvider);
      await viewModel.createCategory('  Food  ');

      final repository = container.read(pickerRepositoryProvider);
      final categories = await repository.watchCategories().first;
      expect(categories.single.category.name, 'Food');
    });

    test('delete then restore round-trips the category and its pickers',
        () async {
      final repository = container.read(pickerRepositoryProvider);
      final viewModel = container.read(categoryViewModelProvider);
      final food = await repository.createCategory('Food');
      final dinner = await repository.createPicker('Dinner');
      await repository.setPickerCategory(dinner, food);
      final summary = (await repository.watchCategories().first).single;

      await viewModel.deleteCategory(summary);
      expect(await repository.watchCategories().first, isEmpty);
      expect(
        (await repository.watchPickers().first).single.picker.categoryId,
        isNull,
      );

      await viewModel.restoreCategory(summary);
      expect((await repository.watchCategories().first).single, summary);
    });

    test('the filter starts at All and can be changed', () {
      container.listen(categoryFilterProvider, (_, _) {});
      expect(container.read(categoryFilterProvider), isNull);

      container.read(categoryFilterProvider.notifier).select(5);
      expect(container.read(categoryFilterProvider), 5);

      container.read(categoryFilterProvider.notifier).select(null);
      expect(container.read(categoryFilterProvider), isNull);
    });
  });
}
