import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/presentation/view_models/picker_detail_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/name_input_sheet.dart';

/// Opens a bottom sheet for adding an option to [pickerId], or renaming an
/// existing option when [optionId] and [initialLabel] are supplied.
Future<void> showOptionLabelSheet(
  BuildContext context,
  WidgetRef ref, {
  required int pickerId,
  int? optionId,
  String? initialLabel,
}) {
  final viewModel = ref.read(pickerDetailViewModelProvider);
  final isRename = optionId != null;
  return showNameInputSheet(
    context,
    title: isRename ? 'Rename option' : 'New option',
    submitLabel: isRename ? 'Save' : 'Add',
    initialValue: initialLabel,
    validator: viewModel.validateLabel,
    onSubmit: (label) async {
      if (isRename) {
        await viewModel.renameOption(optionId, label);
      } else {
        await viewModel.addOption(pickerId, label);
      }
    },
  );
}
