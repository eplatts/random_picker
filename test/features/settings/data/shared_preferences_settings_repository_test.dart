import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/settings/data/shared_preferences_settings_repository.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferencesSettingsRepository> create(
    Map<String, Object> initial,
  ) async {
    SharedPreferences.setMockInitialValues(initial);
    return SharedPreferencesSettingsRepository(
      await SharedPreferences.getInstance(),
    );
  }

  test('defaults to system when nothing is saved', () async {
    final repository = await create({});
    expect(repository.loadThemeMode(), AppThemeMode.system);
  });

  test('falls back to system for an unrecognised stored value', () async {
    final repository = await create({
      SharedPreferencesSettingsRepository.themeModeKey: 'sepia',
    });
    expect(repository.loadThemeMode(), AppThemeMode.system);
  });

  test('a saved mode is loaded back, including by a new instance', () async {
    final repository = await create({});
    await repository.saveThemeMode(AppThemeMode.dark);

    expect(repository.loadThemeMode(), AppThemeMode.dark);
    final reopened = SharedPreferencesSettingsRepository(
      await SharedPreferences.getInstance(),
    );
    expect(reopened.loadThemeMode(), AppThemeMode.dark);
  });
}
