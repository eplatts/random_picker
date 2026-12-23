import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/domain/category.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/copy_name.dart';
import 'package:random_picker/features/pickers/domain/picker.dart';
import 'package:random_picker/features/pickers/domain/picker_details.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';

/// Drift-backed implementation of [PickerRepository].
class DriftPickerRepository implements PickerRepository {
  DriftPickerRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<PickerSummary>> watchPickers() {
    final optionCount = _db.pickerOptions.id.count();
    final query = _db.select(_db.pickers).join([
      leftOuterJoin(
        _db.pickerOptions,
        _db.pickerOptions.pickerId.equalsExp(_db.pickers.id),
        useColumns: false,
      ),
    ])
      ..addColumns([optionCount])
      ..groupBy([_db.pickers.id])
      ..orderBy([
        OrderingTerm.desc(_db.pickers.isFavorite),
        OrderingTerm.asc(_db.pickers.createdAt),
        OrderingTerm.asc(_db.pickers.id),
      ]);

    return query.watch().map(
          (rows) => rows
              .map(
                (row) => PickerSummary(
                  picker: row.readTable(_db.pickers).toDomain(),
                  optionCount: row.read(optionCount) ?? 0,
                ),
              )
              .toList(),
        );
  }

  @override
  Stream<PickerDetails?> watchPicker(int pickerId) {
    final query = _db.select(_db.pickers).join([
      leftOuterJoin(
        _db.pickerOptions,
        _db.pickerOptions.pickerId.equalsExp(_db.pickers.id),
      ),
    ])
      ..where(_db.pickers.id.equals(pickerId))
      ..orderBy([OrderingTerm.asc(_db.pickerOptions.id)]);

    return query.watch().map((rows) {
      if (rows.isEmpty) {
        return null;
      }
      final picker = rows.first.readTable(_db.pickers).toDomain();
      final options = rows
          .map((row) => row.readTableOrNull(_db.pickerOptions))
          .nonNulls
          .map((row) => row.toDomain())
          .toList();
      return PickerDetails(picker: picker, options: options);
    });
  }

  @override
  Future<int> createPicker(String name) =>
      _db.into(_db.pickers).insert(PickersCompanion.insert(name: name));

  @override
  Future<void> renamePicker(int pickerId, String newName) =>
      (_db.update(_db.pickers)..where((p) => p.id.equals(pickerId)))
          .write(PickersCompanion(name: Value(newName)));

  @override
  Stream<List<CategorySummary>> watchCategories() {
    final query = _db.select(_db.categories).join([
      leftOuterJoin(
        _db.pickers,
        _db.pickers.categoryId.equalsExp(_db.categories.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.asc(_db.categories.createdAt),
        OrderingTerm.asc(_db.categories.id),
        OrderingTerm.asc(_db.pickers.id),
      ]);

    return query.watch().map((rows) {
      final categories = <int, Category>{};
      final pickerIds = <int, List<int>>{};
      for (final row in rows) {
        final category = row.readTable(_db.categories).toDomain();
        categories[category.id] = category;
        final ids = pickerIds.putIfAbsent(category.id, () => []);
        final picker = row.readTableOrNull(_db.pickers);
        if (picker != null) ids.add(picker.id);
      }
      return [
        for (final category in categories.values)
          CategorySummary(
            category: category,
            pickerIds: pickerIds[category.id]!,
          ),
      ];
    });
  }

  @override
  Future<int> createCategory(String name) =>
      _db.into(_db.categories).insert(CategoriesCompanion.insert(name: name));

  @override
  Future<int> createCategoryForPicker(String name, int pickerId) =>
      _db.transaction(() async {
        final categoryId = await createCategory(name);
        await setPickerCategory(pickerId, categoryId);
        return categoryId;
      });

  @override
  Future<void> renameCategory(int categoryId, String newName) =>
      (_db.update(_db.categories)..where((c) => c.id.equals(categoryId)))
          .write(CategoriesCompanion(name: Value(newName)));

  @override
  Future<void> deleteCategory(int categoryId) =>
      (_db.delete(_db.categories)..where((c) => c.id.equals(categoryId))).go();

  @override
  Future<void> restoreCategory(Category category, List<int> pickerIds) =>
      _db.transaction(() async {
        await _db.into(_db.categories).insert(
              CategoriesCompanion.insert(
                id: Value(category.id),
                name: category.name,
                createdAt: Value(category.createdAt),
              ),
            );
        await (_db.update(_db.pickers)
              ..where((p) => p.id.isIn(pickerIds) & p.categoryId.isNull()))
            .write(PickersCompanion(categoryId: Value(category.id)));
      });

  @override
  Future<void> setPickerCategory(int pickerId, int? categoryId) =>
      (_db.update(_db.pickers)..where((p) => p.id.equals(pickerId)))
          .write(PickersCompanion(categoryId: Value(categoryId)));

  @override
  Future<void> setFavorite(int pickerId, {required bool isFavorite}) =>
      (_db.update(_db.pickers)..where((p) => p.id.equals(pickerId)))
          .write(PickersCompanion(isFavorite: Value(isFavorite)));

  @override
  Future<void> deletePicker(int pickerId) =>
      (_db.delete(_db.pickers)..where((p) => p.id.equals(pickerId))).go();

  @override
  Future<int> duplicatePicker(int pickerId) => _db.transaction(() async {
        final source = await (_db.select(_db.pickers)
              ..where((p) => p.id.equals(pickerId)))
            .getSingleOrNull();
        if (source == null) {
          throw StateError('Picker $pickerId does not exist');
        }
        final existingNames =
            (await _db.select(_db.pickers).get()).map((p) => p.name);
        // The copy stays in the original's category, but is not a favorite.
        final copyId = await _db.into(_db.pickers).insert(
              PickersCompanion.insert(
                name: nextCopyName(source.name, existingNames),
                categoryId: Value(source.categoryId),
              ),
            );
        final options = await (_db.select(_db.pickerOptions)
              ..where((o) => o.pickerId.equals(pickerId))
              ..orderBy([(o) => OrderingTerm.asc(o.id)]))
            .get();
        for (final option in options) {
          await addOption(copyId, option.label);
        }
        return copyId;
      });

  @override
  Future<int> addOption(int pickerId, String label) =>
      _db.into(_db.pickerOptions).insert(
            PickerOptionsCompanion.insert(pickerId: pickerId, label: label),
          );

  @override
  Future<void> renameOption(int optionId, String newLabel) =>
      (_db.update(_db.pickerOptions)..where((o) => o.id.equals(optionId)))
          .write(PickerOptionsCompanion(label: Value(newLabel)));

  @override
  Future<void> deleteOption(int optionId) =>
      (_db.delete(_db.pickerOptions)..where((o) => o.id.equals(optionId)))
          .go();
}

extension on CategoryRow {
  Category toDomain() => Category(id: id, name: name, createdAt: createdAt);
}

extension on PickerRow {
  Picker toDomain() => Picker(
        id: id,
        name: name,
        createdAt: createdAt,
        isFavorite: isFavorite,
        categoryId: categoryId,
      );
}

extension on PickerOptionRow {
  PickerOption toDomain() =>
      PickerOption(id: id, pickerId: pickerId, label: label);
}

final Provider<PickerRepository> pickerRepositoryProvider =
    Provider<PickerRepository>(
  (ref) => DriftPickerRepository(ref.watch(appDatabaseProvider)),
);
