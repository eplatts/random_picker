import 'package:random_picker/features/pickers/domain/category.dart';
import 'package:random_picker/features/pickers/domain/category_summary.dart';
import 'package:random_picker/features/pickers/domain/picker_details.dart';
import 'package:random_picker/features/pickers/domain/picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';

/// Wraps a real repository but makes every write fail while [failWrites] is
/// set, so tests can exercise the UI's error handling. Reads pass through.
class FailingPickerRepository implements PickerRepository {
  FailingPickerRepository(this._inner);

  final PickerRepository _inner;

  bool failWrites = false;

  Future<T> _write<T>(Future<T> Function() action) {
    if (failWrites) {
      return Future<T>.error(StateError('simulated write failure'));
    }
    return action();
  }

  @override
  Stream<List<PickerSummary>> watchPickers() => _inner.watchPickers();

  @override
  Stream<PickerDetails?> watchPicker(int pickerId) =>
      _inner.watchPicker(pickerId);

  @override
  Future<int> createPicker(String name) =>
      _write(() => _inner.createPicker(name));

  @override
  Future<void> renamePicker(int pickerId, String newName) =>
      _write(() => _inner.renamePicker(pickerId, newName));

  @override
  Future<void> deletePicker(int pickerId) =>
      _write(() => _inner.deletePicker(pickerId));

  @override
  Stream<List<CategorySummary>> watchCategories() => _inner.watchCategories();

  @override
  Future<int> createCategory(String name) =>
      _write(() => _inner.createCategory(name));

  @override
  Future<int> createCategoryForPicker(String name, int pickerId) =>
      _write(() => _inner.createCategoryForPicker(name, pickerId));

  @override
  Future<void> renameCategory(int categoryId, String newName) =>
      _write(() => _inner.renameCategory(categoryId, newName));

  @override
  Future<void> deleteCategory(int categoryId) =>
      _write(() => _inner.deleteCategory(categoryId));

  @override
  Future<void> restoreCategory(Category category, List<int> pickerIds) =>
      _write(() => _inner.restoreCategory(category, pickerIds));

  @override
  Future<void> setPickerCategory(int pickerId, int? categoryId) =>
      _write(() => _inner.setPickerCategory(pickerId, categoryId));

  @override
  Future<void> setFavorite(int pickerId, {required bool isFavorite}) =>
      _write(() => _inner.setFavorite(pickerId, isFavorite: isFavorite));

  @override
  Future<int> duplicatePicker(int pickerId) =>
      _write(() => _inner.duplicatePicker(pickerId));

  @override
  Future<int> addOption(int pickerId, String label) =>
      _write(() => _inner.addOption(pickerId, label));

  @override
  Future<void> renameOption(int optionId, String newLabel) =>
      _write(() => _inner.renameOption(optionId, newLabel));

  @override
  Future<void> deleteOption(int optionId) =>
      _write(() => _inner.deleteOption(optionId));
}
