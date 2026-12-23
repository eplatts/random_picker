import 'package:random_picker/features/pickers/domain/category.dart';

/// A category together with the pickers filed under it.
class CategorySummary {
  const CategorySummary({required this.category, required this.pickerIds});

  final Category category;

  /// Ids of the pickers in this category (also lets a delete be undone).
  final List<int> pickerIds;

  int get pickerCount => pickerIds.length;

  @override
  bool operator ==(Object other) =>
      other is CategorySummary &&
      other.category == category &&
      _sameIds(other.pickerIds, pickerIds);

  @override
  int get hashCode => Object.hash(category, Object.hashAll(pickerIds));

  @override
  String toString() => 'CategorySummary($category, $pickerCount pickers)';

  static bool _sameIds(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
