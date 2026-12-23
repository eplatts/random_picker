import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/settings/data/in_memory_settings_repository.dart';
import 'package:random_picker/features/settings/domain/settings_repository.dart';

/// Defaults to an in-memory store; `main` overrides it with the persistent
/// implementation once `SharedPreferences` has loaded.
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => InMemorySettingsRepository());
