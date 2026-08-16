import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/presentation/view_models/home_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/name_input_sheet.dart';

/// Opens a bottom sheet for creating a picker, or renaming an existing one
/// when [pickerId] and [initialName] are supplied.
Future<void> showPickerNameSheet(
  BuildContext context,
  WidgetRef ref, {
  int? pickerId,
  String? initialName,
}) {
  final viewModel = ref.read(homeViewModelProvider);
  final isRename = pickerId != null;
  return showNameInputSheet(
    context,
    title: isRename ? 'Rename picker' : 'New picker',
    submitLabel: isRename ? 'Save' : 'Create',
    initialValue: initialName,
    validator: viewModel.validateName,
    onSubmit: (name) => isRename
        ? viewModel.renamePicker(pickerId, name)
        : viewModel.createPicker(name),
  );
}
