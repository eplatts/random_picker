import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/category_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/delete_category_dialog.dart';
import 'package:random_picker/features/pickers/presentation/widgets/name_input_sheet.dart';

/// Lists categories with add, rename and delete.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categorySummariesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
              'Something went wrong loading your categories.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (summaries) => summaries.isEmpty
            ? const _EmptyState()
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final summary in summaries)
                    _CategoryTile(summary: summary),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(_showNameSheet(context, ref)),
        tooltip: 'New category',
        child: const Icon(Icons.add),
      ),
    );
  }
}

Future<void> _showNameSheet(
  BuildContext context,
  WidgetRef ref, {
  CategorySummary? existing,
}) {
  final viewModel = ref.read(categoryViewModelProvider);
  return showNameInputSheet(
    context,
    title: existing == null ? 'New category' : 'Rename category',
    submitLabel: existing == null ? 'Create' : 'Save',
    initialValue: existing?.category.name,
    validator: viewModel.validateName,
    onSubmit: (name) => existing == null
        ? viewModel.createCategory(name)
        : viewModel.renameCategory(existing.category.id, name),
  );
}

enum _CategoryAction { rename, delete }

class _CategoryTile extends ConsumerWidget {
  const _CategoryTile({required this.summary});

  final CategorySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = summary.pickerCount;
    return ListTile(
      title: Text(summary.category.name),
      subtitle: Text(count == 1 ? '1 picker' : '$count pickers'),
      trailing: PopupMenuButton<_CategoryAction>(
        tooltip: 'Actions for ${summary.category.name}',
        onSelected: (action) {
          switch (action) {
            case _CategoryAction.rename:
              unawaited(_showNameSheet(context, ref, existing: summary));
            case _CategoryAction.delete:
              unawaited(
                confirmDeleteCategory(context, ref, summary: summary),
              );
          }
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: _CategoryAction.rename, child: Text('Rename')),
          PopupMenuItem(value: _CategoryAction.delete, child: Text('Delete')),
        ],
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
            Icon(Icons.label_outline, size: 64, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text('No categories yet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Create a category to group your pickers.',
              style: textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
