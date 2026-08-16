import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_details.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/presentation/view_models/label_validator.dart'
    as label_validator;

/// A single picker with its options, re-emitting whenever either changes.
final pickerDetailsProvider = StreamProvider.family<PickerDetails?, int>(
  (ref, pickerId) => ref.watch(pickerRepositoryProvider).watchPicker(pickerId),
);

/// Commands the picker detail screen can issue against the repository.
///
/// Validation lives here rather than in widget callbacks, so it can be
/// unit-tested without pumping a widget tree.
class PickerDetailViewModel {
  PickerDetailViewModel(this._repository);

  final PickerRepository _repository;

  /// Returns an error message for [value], or `null` if it is a valid label.
  String? validateLabel(String value) => label_validator.validateLabel(value);

  Future<int> addOption(int pickerId, String label) =>
      _repository.addOption(pickerId, label.trim());

  Future<void> renameOption(int optionId, String label) =>
      _repository.renameOption(optionId, label.trim());

  Future<void> deleteOption(int optionId) =>
      _repository.deleteOption(optionId);
}

final Provider<PickerDetailViewModel> pickerDetailViewModelProvider =
    Provider<PickerDetailViewModel>(
  (ref) => PickerDetailViewModel(ref.watch(pickerRepositoryProvider)),
);
