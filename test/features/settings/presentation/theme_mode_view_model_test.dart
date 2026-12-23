import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/settings/data/in_memory_settings_repository.dart';
import 'package:random_picker/features/settings/data/settings_repository_provider.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/domain/settings_repository.dart';
import 'package:random_picker/features/settings/presentation/view_models/theme_mode_view_model.dart';

class _FailingSaveRepository extends InMemorySettingsRepository {
  @override
  Future<void> saveThemeMode(AppThemeMode mode) =>
      Future<void>.error(StateError('disk full'));
}

ProviderContainer _container(SettingsRepository repository) {
  final container = ProviderContainer(
    overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('starts with the saved preference', () async {
    final repository = InMemorySettingsRepository();
    await repository.saveThemeMode(AppThemeMode.light);

    final container = _container(repository);

    expect(container.read(themeModeViewModelProvider), AppThemeMode.light);
  });

  test('setThemeMode updates state and persists', () async {
    final repository = InMemorySettingsRepository();
    final container = _container(repository);

    await container
        .read(themeModeViewModelProvider.notifier)
        .setThemeMode(AppThemeMode.dark);

    expect(container.read(themeModeViewModelProvider), AppThemeMode.dark);
    expect(repository.loadThemeMode(), AppThemeMode.dark);
  });

  test('a failed save still applies the choice for this session', () async {
    final container = _container(_FailingSaveRepository());

    await container
        .read(themeModeViewModelProvider.notifier)
        .setThemeMode(AppThemeMode.dark);

    expect(container.read(themeModeViewModelProvider), AppThemeMode.dark);
  });
}
