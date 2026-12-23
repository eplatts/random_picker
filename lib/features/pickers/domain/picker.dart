/// A named collection of options the user can randomly pick from.
class Picker {
  const Picker({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isFavorite = false,
    this.categoryId,
  });

  final int id;
  final String name;
  final DateTime createdAt;

  /// Favorite pickers are listed first.
  final bool isFavorite;

  /// The category this picker is filed under, or `null` if uncategorized.
  final int? categoryId;

  @override
  bool operator ==(Object other) =>
      other is Picker &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      other.isFavorite == isFavorite &&
      other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(id, name, createdAt, isFavorite, categoryId);

  @override
  String toString() => 'Picker(id: $id, name: $name, favorite: $isFavorite)';
}
