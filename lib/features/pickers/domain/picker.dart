/// A named collection of options the user can randomly pick from.
class Picker {
  const Picker({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isFavorite = false,
  });

  final int id;
  final String name;
  final DateTime createdAt;

  /// Favorite pickers are listed first.
  final bool isFavorite;

  @override
  bool operator ==(Object other) =>
      other is Picker &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt &&
      other.isFavorite == isFavorite;

  @override
  int get hashCode => Object.hash(id, name, createdAt, isFavorite);

  @override
  String toString() => 'Picker(id: $id, name: $name, favorite: $isFavorite)';
}
