import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/label_validator.dart';

/// The home screen's view model: the current pickers with option counts,
/// re-emitting whenever the underlying data changes.
///
/// The view watches the resulting [AsyncValue] and renders its
/// loading, error, or data state.
final StreamProvider<List<PickerSummary>> pickerSummariesProvider =
    StreamProvider<List<PickerSummary>>(
  (ref) => ref.watch(pickerRepositoryProvider).watchPickers(),
);

/// Commands the home screen can issue against the picker repository.
///
/// Validation lives here rather than in widget callbacks, so it can be
/// unit-tested without pumping a widget tree.
class HomeViewModel {
  HomeViewModel(this._repository);

  final PickerRepository _repository;

  /// Returns an error message for [value], or `null` if it is a valid name.
  String? validateName(String value) => validateLabel(value);

  Future<void> createPicker(String name) =>
      _repository.createPicker(name.trim());

  Future<void> renamePicker(int pickerId, String name) =>
      _repository.renamePicker(pickerId, name.trim());

  Future<void> deletePicker(int pickerId) =>
      _repository.deletePicker(pickerId);

  Future<void> setFavorite(int pickerId, {required bool isFavorite}) =>
      _repository.setFavorite(pickerId, isFavorite: isFavorite);

  Future<void> duplicatePicker(int pickerId) =>
      _repository.duplicatePicker(pickerId);
}

final Provider<HomeViewModel> homeViewModelProvider = Provider<HomeViewModel>(
  (ref) => HomeViewModel(ref.watch(pickerRepositoryProvider)),
);
