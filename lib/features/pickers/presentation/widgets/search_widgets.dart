import 'package:flutter/material.dart';

/// Text field shown in the app bar while searching.
class SearchAppBarField extends StatelessWidget {
  const SearchAppBarField({
    required this.hint,
    required this.onChanged,
    super.key,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      autofocus: true,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(hintText: hint, border: InputBorder.none),
      onChanged: onChanged,
    );
  }
}

/// Shown when a search matches nothing.
class NoMatchesState extends StatelessWidget {
  const NoMatchesState({required this.query, super.key});

  final String query;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Scrollable so it never overflows with the keyboard open or in landscape.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off, size: 48, color: colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'No matches for "${query.trim()}"',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
