import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/picker.dart';
import 'package:random_picker/features/pickers/presentation/view_models/category_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/name_input_sheet.dart';

/// Horizontal row of "All" plus one chip per category, filtering Home.
class CategoryFilterChips extends ConsumerWidget {
  const CategoryFilterChips({
    required this.categories,
    required this.selectedId,
    super.key,
  });

  final List<CategorySummary> categories;

  /// The active category id, or `null` for "All".
  final int? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.read(categoryFilterProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: selectedId == null,
            onSelected: (_) => filter.select(null),
          ),
          for (final summary in categories) ...[
            const SizedBox(width: 8),
            ChoiceChip(
              label: Text(summary.category.name),
              selected: selectedId == summary.category.id,
              onSelected: (_) => filter.select(summary.category.id),
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens a sheet to file [picker] under a category, remove it from its
/// category, or create a new category and file it there.
Future<void> showPickerCategorySheet(
  BuildContext context,
  WidgetRef ref, {
  required Picker picker,
  required List<CategorySummary> categories,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final viewModel = ref.read(categoryViewModelProvider);

  Future<void> assign(int? categoryId) => runGuarded(
        messenger,
        () => viewModel.setPickerCategory(picker.id, categoryId),
        failureMessage: 'Could not change the category. Please try again.',
      );

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Category for ${picker.name}',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: Icon(
                picker.categoryId == null
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: const Text('None'),
              selected: picker.categoryId == null,
              onTap: () {
                Navigator.of(sheetContext).pop();
                unawaited(assign(null));
              },
            ),
            for (final summary in categories)
              ListTile(
                leading: Icon(
                  picker.categoryId == summary.category.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(summary.category.name),
                selected: picker.categoryId == summary.category.id,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(assign(summary.category.id));
                },
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('New category…'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                unawaited(
                  showNameInputSheet(
                    context,
                    title: 'New category',
                    submitLabel: 'Create',
                    validator: viewModel.validateName,
                    onSubmit: (name) =>
                        viewModel.createCategoryForPicker(name, picker.id),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
