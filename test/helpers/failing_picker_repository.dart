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
