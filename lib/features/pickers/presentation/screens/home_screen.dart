import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:random_picker/app/router.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/category_view_model.dart';
import 'package:random_picker/features/pickers/presentation/view_models/home_view_model.dart';
import 'package:random_picker/features/pickers/presentation/view_models/search_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/category_widgets.dart';
import 'package:random_picker/features/pickers/presentation/widgets/delete_picker_dialog.dart';
import 'package:random_picker/features/pickers/presentation/widgets/picker_name_sheet.dart';
import 'package:random_picker/features/pickers/presentation/widgets/search_widgets.dart';
import 'package:random_picker/features/settings/presentation/widgets/theme_mode_button.dart';

/// Landing screen listing the user's saved pickers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pickers = ref.watch(pickerSummariesProvider);
    final categories = ref.watch(categorySummariesProvider).value ?? const [];
    final selectedCategory = ref.watch(categoryFilterProvider);
    // A filter pointing at a category that no longer exists means "All".
    final activeCategory =
        categories.any((c) => c.category.id == selectedCategory)
            ? selectedCategory
            : null;
    final query = ref.watch(homeSearchProvider);
    final search = ref.read(homeSearchProvider.notifier);
    return PopScope(
      // Back closes search first, then leaves the screen.
      canPop: query == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) search.close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: query == null
              ? const Text('Random Picker')
              : SearchAppBarField(
                  hint: 'Search pickers',
                  onChanged: search.update,
                ),
          actions: query == null
              ? [
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: 'Search pickers',
                    onPressed: search.open,
                  ),
                  IconButton(
                    icon: const Icon(Icons.label_outline),
                    tooltip: 'Manage categories',
                    onPressed: () =>
                        unawaited(context.push<void>(AppRoutes.categories)),
                  ),
                  const ThemeModeButton(),
                ]
              : [
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close search',
                    onPressed: search.close,
                  ),
                ],
        ),
        body: pickers.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => const _ErrorState(),
          data: (summaries) {
            if (summaries.isEmpty) return const _EmptyState();
            final inCategory = filterByCategory(summaries, activeCategory);
            final shown = filterPickerSummaries(inCategory, query ?? '');
            return Column(
              children: [
                if (categories.isNotEmpty)
                  CategoryFilterChips(
                    categories: categories,
                    selectedId: activeCategory,
                  ),
                Expanded(
                  // An empty category is reported as such, even mid-search;
                  // "no matches" is only for a search that filters out a
                  // non-empty list.
                  child: shown.isNotEmpty
                      ? _PickerList(summaries: shown, categories: categories)
                      : inCategory.isEmpty
                          ? const _EmptyCategoryState()
                          : NoMatchesState(query: query ?? ''),
                ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            // A new picker might not match the filter; don't hide it.
            search.close();
            unawaited(showPickerNameSheet(context, ref));
          },
          tooltip: 'New picker',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _PickerList extends ConsumerWidget {
  const _PickerList({required this.summaries, required this.categories});

  final List<PickerSummary> summaries;
  final List<CategorySummary> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: summaries.length,
      itemBuilder: (context, index) {
        final summary = summaries[index];
        return ListTile(
          // Decorative initial; the title already carries the name.
          leading: ExcludeSemantics(
            child: CircleAvatar(
              child: Text(summary.picker.name.characters.first.toUpperCase()),
            ),
          ),
          title: Text(summary.picker.name),
          subtitle: Text(_subtitle(summary)),
          onTap: () {
            // Leaving Home resets search, so coming back shows the full list.
            ref.read(homeSearchProvider.notifier).close();
            unawaited(
              context.push<void>(AppRoutes.pickerDetailPath(summary.picker.id)),
            );
          },
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  summary.picker.isFavorite ? Icons.star : Icons.star_border,
                ),
                tooltip: summary.picker.isFavorite
                    ? 'Remove ${summary.picker.name} from favorites'
                    : 'Add ${summary.picker.name} to favorites',
                onPressed: () =>
                    unawaited(_toggleFavorite(context, ref, summary)),
              ),
              PopupMenuButton<_PickerAction>(
                tooltip: 'Actions for ${summary.picker.name}',
                onSelected: (action) =>
                    _handleAction(context, ref, summary, action),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _PickerAction.rename,
                    child: Text('Rename'),
                  ),
                  PopupMenuItem(
                    value: _PickerAction.category,
                    child: Text('Category…'),
                  ),
                  PopupMenuItem(
                    value: _PickerAction.duplicate,
                    child: Text('Duplicate'),
                  ),
                  PopupMenuItem(
                    value: _PickerAction.delete,
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    PickerSummary summary,
    _PickerAction action,
  ) {
    switch (action) {
      case _PickerAction.rename:
        unawaited(
          showPickerNameSheet(
            context,
            ref,
            pickerId: summary.picker.id,
            initialName: summary.picker.name,
          ),
        );
      case _PickerAction.category:
        unawaited(
          showPickerCategorySheet(
            context,
            ref,
            picker: summary.picker,
            categories: categories,
          ),
        );
      case _PickerAction.duplicate:
        unawaited(_duplicate(context, ref, summary));
      case _PickerAction.delete:
        unawaited(
          confirmDeletePicker(
            context,
            ref,
            pickerId: summary.picker.id,
            pickerName: summary.picker.name,
          ),
        );
    }
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    PickerSummary summary,
  ) async {
    await runGuarded(
      ScaffoldMessenger.of(context),
      () => ref
          .read(homeViewModelProvider)
          .setFavorite(
            summary.picker.id,
            isFavorite: !summary.picker.isFavorite,
          ),
      failureMessage: 'Could not update favorites. Please try again.',
    );
  }

  Future<void> _duplicate(
    BuildContext context,
    WidgetRef ref,
    PickerSummary summary,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final succeeded = await runGuarded(
      messenger,
      () => ref.read(homeViewModelProvider).duplicatePicker(summary.picker.id),
      failureMessage: 'Could not duplicate the picker. Please try again.',
    );
    if (succeeded) {
      messenger.showSnackBar(
        SnackBar(content: Text('Duplicated "${summary.picker.name}"')),
      );
    }
  }

  String _subtitle(PickerSummary summary) {
    final options = _optionCountLabel(summary.optionCount);
    final categoryName = categories
        .where((c) => c.category.id == summary.picker.categoryId)
        .map((c) => c.category.name)
        .firstOrNull;
    return categoryName == null ? options : '$options · $categoryName';
  }

  String _optionCountLabel(int count) =>
      count == 1 ? '1 option' : '$count options';
}

enum _PickerAction { rename, category, duplicate, delete }

/// Shown when the selected category has no pickers.
class _EmptyCategoryState extends StatelessWidget {
  const _EmptyCategoryState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.label_outline, size: 48, color: colorScheme.primary),
            const SizedBox(height: 16),
            const Text(
              'No pickers in this category.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.casino_outlined, size: 64, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text('No pickers yet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Create a picker to let chance decide for you.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorScheme.error),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong loading your pickers.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
