import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/presentation/view_models/home_view_model.dart';

/// Shows a confirmation dialog, deleting [pickerId] if the user confirms.
///
/// Guards against accidentally deleting a picker the user meant to keep —
/// a separate concern from name validation.
Future<void> confirmDeletePicker(
  BuildContext context,
  WidgetRef ref, {
  required int pickerId,
  required String pickerName,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete picker?'),
      content: Text(
        '"$pickerName" and its options will be deleted. '
        'This cannot be undone.',
      ),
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
  if (confirmed ?? false) {
    await runGuarded(
      messenger,
      () => ref.read(homeViewModelProvider).deletePicker(pickerId),
      failureMessage: 'Could not delete the picker. Please try again.',
    );
  }
}
