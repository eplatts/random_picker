import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/settings/data/settings_repository_provider.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';

/// Holds the current theme preference and persists changes.
class ThemeModeViewModel extends Notifier<AppThemeMode> {
  @override
  AppThemeMode build() => ref.read(settingsRepositoryProvider).loadThemeMode();

  /// Applies [mode] immediately, then saves it. A failed save is ignored:
  /// the choice still applies for this session, it just won't persist.
  Future<void> setThemeMode(AppThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    try {
      await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
    } on Object {
      // Non-critical preference; see doc comment.
    }
  }
}

final NotifierProvider<ThemeModeViewModel, AppThemeMode>
    themeModeViewModelProvider =
    NotifierProvider<ThemeModeViewModel, AppThemeMode>(ThemeModeViewModel.new);
