import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PickerRow')
class Pickers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 50)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();

  /// The picker's category, or null if uncategorized. Deleting a category
  /// keeps its pickers and clears this.
  IntColumn get categoryId => integer()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
}

@DataClassName('PickerOptionRow')
class PickerOptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get pickerId =>
      integer().references(Pickers, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text().withLength(min: 1, max: 100)();
}

@DriftDatabase(tables: [Categories, Pickers, PickerOptions])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Opens the on-device database file.
  AppDatabase.open() : super(driftDatabase(name: 'random_picker'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          // v2 (PBI-11): favorites. Existing pickers become not-favorite.
          if (from < 2) {
            await migrator.addColumn(pickers, pickers.isFavorite);
          }
          // v3 (PBI-12): categories. Existing pickers stay uncategorized.
          if (from < 3) {
            await migrator.createTable(categories);
            await migrator.addColumn(pickers, pickers.categoryId);
          }
        },
        beforeOpen: (details) async {
          // SQLite ships with foreign keys disabled; cascade delete
          // from pickers to options depends on them.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});
