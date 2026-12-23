import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/database/app_database.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';

/// Opens an in-memory database that already holds a schema-v1 file (the
/// layout shipped before favorites existed) with some user data in it.
AppDatabase _openV1Database() => AppDatabase(
  NativeDatabase.memory(
    setup: (raw) {
      raw
        ..execute('''
              CREATE TABLE pickers (
                id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                name TEXT NOT NULL,
                created_at INTEGER NOT NULL
                  DEFAULT (CAST(strftime('%s', 'now') AS INTEGER))
              )
            ''')
        ..execute('''
              CREATE TABLE picker_options (
                id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
                picker_id INTEGER NOT NULL
                  REFERENCES pickers (id) ON DELETE CASCADE,
                label TEXT NOT NULL
              )
            ''')
        ..execute(
          "INSERT INTO pickers (name, created_at) VALUES ('Dinner', 1700000000)",
        )
        ..execute(
          "INSERT INTO pickers (name, created_at) VALUES ('Movies', 1700000100)",
        )
        ..execute(
          "INSERT INTO picker_options (picker_id, label) VALUES (1, 'Sushi')",
        )
        ..execute(
          "INSERT INTO picker_options (picker_id, label) VALUES (1, 'Tacos')",
        )
        ..execute('PRAGMA user_version = 1');
    },
  ),
);

void main() {
  test('upgrading from v1 keeps pickers and options, none favorite', () async {
    final db = _openV1Database();
    addTearDown(db.close);
    final repository = DriftPickerRepository(db);

    final summaries = await repository.watchPickers().first;

    expect(summaries.map((s) => s.picker.name), ['Dinner', 'Movies']);
    expect(summaries.map((s) => s.optionCount), [2, 0]);
    expect(summaries.every((s) => !s.picker.isFavorite), isTrue);
    final dinner = await repository.watchPicker(1).first;
    expect(dinner!.options.map((o) => o.label), ['Sushi', 'Tacos']);
  });

  test('the upgraded database records schema version 2', () async {
    final db = _openV1Database();
    addTearDown(db.close);

    final row = await db.customSelect('PRAGMA user_version').getSingle();

    expect(row.read<int>('user_version'), 2);
  });

  test('favorites work on an upgraded database', () async {
    final db = _openV1Database();
    addTearDown(db.close);
    final repository = DriftPickerRepository(db);

    await repository.setFavorite(2, isFavorite: true);

    final summaries = await repository.watchPickers().first;
    expect(summaries.map((s) => s.picker.name), ['Movies', 'Dinner']);
  });

  test('a fresh install starts at schema version 2', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final row = await db.customSelect('PRAGMA user_version').getSingle();

    expect(row.read<int>('user_version'), 2);
  });
}
