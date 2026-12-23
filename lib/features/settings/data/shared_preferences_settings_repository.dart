import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/domain/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [SettingsRepository] backed by `shared_preferences`.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._preferences);

  static const String themeModeKey = 'theme_mode';

  final SharedPreferences _preferences;

  @override
  AppThemeMode loadThemeMode() {
    final stored = _preferences.getString(themeModeKey);
    for (final mode in AppThemeMode.values) {
      if (mode.name == stored) return mode;
    }
    return AppThemeMode.system;
  }

  @override
  Future<void> saveThemeMode(AppThemeMode mode) =>
      _preferences.setString(themeModeKey, mode.name);
}
