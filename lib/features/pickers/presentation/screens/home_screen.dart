import 'package:flutter/material.dart';

/// Landing screen listing the user's saved pickers.
///
/// Placeholder shell for now; the real list arrives with PBI-3.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Random Picker'),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.casino_outlined,
              size: 64,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Your pickers will appear here',
              style: textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
