import 'package:random_picker/features/pickers/domain/category.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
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

  /// All categories with their picker counts, in creation order.
  Stream<List<CategorySummary>> watchCategories();

  /// Creates a category and returns its id.
  Future<int> createCategory(String name);

  /// Creates a category and files [pickerId] under it in one atomic step, so
  /// a failure never leaves an unused category behind. Returns its id.
  Future<int> createCategoryForPicker(String name, int pickerId);

  Future<void> renameCategory(int categoryId, String newName);

  /// Deletes a category. Its pickers are kept and become uncategorized.
  Future<void> deleteCategory(int categoryId);

  /// Undoes [deleteCategory]: recreates [category] with its original id and
  /// refiles [pickerIds] under it. A picker that was deleted, or has since
  /// been filed under another category, is left alone.
  Future<void> restoreCategory(Category category, List<int> pickerIds);

  /// Files a picker under [categoryId], or clears its category when `null`.
  Future<void> setPickerCategory(int pickerId, int? categoryId);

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
