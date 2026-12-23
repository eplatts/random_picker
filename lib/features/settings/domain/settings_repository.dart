import 'package:random_picker/features/settings/domain/app_theme_mode.dart';

/// Persistence for user preferences.
abstract interface class SettingsRepository {
  /// The saved theme preference, or [AppThemeMode.system] if none is saved.
  AppThemeMode loadThemeMode();

  Future<void> saveThemeMode(AppThemeMode mode);
}
