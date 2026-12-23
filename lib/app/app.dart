import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/app/router.dart';
import 'package:random_picker/app/theme/app_theme.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/presentation/view_models/theme_mode_view_model.dart';

/// Root widget: wires the theme and router into a [MaterialApp].
class RandomPickerApp extends ConsumerWidget {
  const RandomPickerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeViewModelProvider);
    return MaterialApp.router(
      title: 'Random Picker',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      routerConfig: appRouter,
    );
  }
}
