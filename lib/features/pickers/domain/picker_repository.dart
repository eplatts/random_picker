import 'package:random_picker/features/pickers/domain/picker_details.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';

/// The single gateway to picker persistence.
///
/// Reads are exposed as streams so the UI updates reactively whenever the
/// underlying data changes. Callers are expected to pass validated input;
/// see the ViewModels for validation rules.
abstract interface class PickerRepository {
  /// All pickers with their option counts: favorites first, then by creation
  /// time within each group.
  Stream<List<PickerSummary>> watchPickers();

  /// A single picker with its options, or `null` if it does not exist.
  Stream<PickerDetails?> watchPicker(int pickerId);

  /// Creates a picker and returns its id.
  Future<int> createPicker(String name);

  Future<void> renamePicker(int pickerId, String newName);

  /// Marks or unmarks a picker as a favorite.
  Future<void> setFavorite(int pickerId, {required bool isFavorite});

  /// Deletes the picker and all of its options.
  Future<void> deletePicker(int pickerId);

  /// Copies a picker and its options, in one atomic step, and returns the
  /// new picker's id.
  ///
  /// The copy is named by `nextCopyName` ("X copy", "X copy 2", ...) so it is
  /// distinguishable from the original. Throws if [pickerId] does not exist;
  /// nothing is written then.
  Future<int> duplicatePicker(int pickerId);

  /// Adds an option to a picker and returns the option id.
  Future<int> addOption(int pickerId, String label);

  Future<void> renameOption(int optionId, String newLabel);

  Future<void> deleteOption(int optionId);
}
