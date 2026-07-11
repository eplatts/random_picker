import 'package:flutter/material.dart';
import 'package:random_picker/app/router.dart';
import 'package:random_picker/app/theme/app_theme.dart';

/// Root widget: wires the theme and router into a [MaterialApp].
class RandomPickerApp extends StatelessWidget {
  const RandomPickerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Random Picker',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: appRouter,
    );
  }
}
