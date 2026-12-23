import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/domain/settings_repository.dart';

/// Non-persistent [SettingsRepository]; the default until the real one is
/// injected at startup, and handy in tests.
class InMemorySettingsRepository implements SettingsRepository {
  AppThemeMode _themeMode = AppThemeMode.system;

  @override
  AppThemeMode loadThemeMode() => _themeMode;

  @override
  Future<void> saveThemeMode(AppThemeMode mode) async => _themeMode = mode;
}
