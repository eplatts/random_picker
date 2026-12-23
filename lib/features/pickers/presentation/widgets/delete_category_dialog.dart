import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/category_view_model.dart';

/// Confirms deleting [summary]'s category (stating how many pickers it
/// affects), deletes it, and offers Undo.
///
/// The pickers are never deleted: they become uncategorized, and Undo
/// restores the category together with its pickers.
Future<void> confirmDeleteCategory(
  BuildContext context,
  WidgetRef ref, {
  required CategorySummary summary,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final viewModel = ref.read(categoryViewModelProvider);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete category?'),
      content: Text(deleteCategoryMessage(summary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (!(confirmed ?? false)) {
    return;
  }
  final deleted = await runGuarded(
    messenger,
    () => viewModel.deleteCategory(summary),
    failureMessage: 'Could not delete the category. Please try again.',
  );
  if (!deleted) {
    return;
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text('Deleted "${summary.category.name}"'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => unawaited(
          runGuarded(
            messenger,
            () => viewModel.restoreCategory(summary),
            failureMessage: 'Could not restore the category.',
          ),
        ),
      ),
    ),
  );
}
