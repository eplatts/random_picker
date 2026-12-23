import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/settings/domain/app_theme_mode.dart';
import 'package:random_picker/features/settings/presentation/view_models/theme_mode_view_model.dart';

/// App-bar menu for choosing System / Light / Dark.
class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  static const Map<AppThemeMode, String> _labels = {
    AppThemeMode.system: 'System',
    AppThemeMode.light: 'Light',
    AppThemeMode.dark: 'Dark',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(themeModeViewModelProvider);
    return PopupMenuButton<AppThemeMode>(
      icon: const Icon(Icons.brightness_6_outlined),
      tooltip: 'Theme',
      onSelected: (mode) => ref
          .read(themeModeViewModelProvider.notifier)
          .setThemeMode(mode)
          .ignore(),
      itemBuilder: (context) => [
        for (final mode in AppThemeMode.values)
          CheckedPopupMenuItem<AppThemeMode>(
            value: mode,
            checked: mode == current,
            child: Text(_labels[mode]!),
          ),
      ],
    );
  }
}
