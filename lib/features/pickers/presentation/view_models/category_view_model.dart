import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/label_validator.dart'
    as label_validator;

/// All categories with their picker counts, re-emitting on every change.
final StreamProvider<List<CategorySummary>> categorySummariesProvider =
    StreamProvider<List<CategorySummary>>(
  (ref) => ref.watch(pickerRepositoryProvider).watchCategories(),
);

/// Which category the Home list is filtered to; `null` shows every picker.
class CategoryFilterViewModel extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? categoryId) => state = categoryId;
}

final NotifierProvider<CategoryFilterViewModel, int?> categoryFilterProvider =
    NotifierProvider.autoDispose<CategoryFilterViewModel, int?>(
  CategoryFilterViewModel.new,
);

/// The pickers in [categoryId], or all of them when it is `null`.
List<PickerSummary> filterByCategory(
  List<PickerSummary> summaries,
  int? categoryId,
) =>
    categoryId == null
        ? summaries
        : [
            for (final summary in summaries)
              if (summary.picker.categoryId == categoryId) summary,
          ];

/// Commands for creating, renaming, deleting and assigning categories.
///
/// Validation lives here so it can be unit-tested without a widget tree.
class CategoryViewModel {
  CategoryViewModel(this._repository);

  final PickerRepository _repository;

  /// Returns an error message for [value], or `null` if it is a valid name.
  String? validateName(String value) => label_validator.validateLabel(value);

  Future<int> createCategory(String name) =>
      _repository.createCategory(name.trim());

  /// Creates a category and files [pickerId] under it, atomically.
  Future<int> createCategoryForPicker(String name, int pickerId) =>
      _repository.createCategoryForPicker(name.trim(), pickerId);

  Future<void> renameCategory(int categoryId, String name) =>
      _repository.renameCategory(categoryId, name.trim());

  /// Deletes the category; its pickers are kept and become uncategorized.
  Future<void> deleteCategory(CategorySummary summary) =>
      _repository.deleteCategory(summary.category.id);

  /// Undoes [deleteCategory], refiling the pickers it held.
  Future<void> restoreCategory(CategorySummary summary) =>
      _repository.restoreCategory(summary.category, summary.pickerIds);

  Future<void> setPickerCategory(int pickerId, int? categoryId) =>
      _repository.setPickerCategory(pickerId, categoryId);
}

final Provider<CategoryViewModel> categoryViewModelProvider =
    Provider<CategoryViewModel>(
  (ref) => CategoryViewModel(ref.watch(pickerRepositoryProvider)),
);

/// The explanation shown before deleting [summary], including how many
/// pickers are affected.
String deleteCategoryMessage(CategorySummary summary) {
  final name = summary.category.name;
  final count = summary.pickerCount;
  final effect = switch (count) {
    0 => 'No pickers are in it.',
    1 => '1 picker will become uncategorized. It will not be deleted.',
    _ => '$count pickers will become uncategorized. They will not be deleted.',
  };
  return '"$name" will be deleted. $effect';
}
