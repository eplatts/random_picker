/// A single choice within a picker.
class PickerOption {
  const PickerOption({
    required this.id,
    required this.pickerId,
    required this.label,
  });

  final int id;
  final int pickerId;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is PickerOption &&
      other.id == id &&
      other.pickerId == pickerId &&
      other.label == label;

  @override
  int get hashCode => Object.hash(id, pickerId, label);

  @override
  String toString() => 'PickerOption(id: $id, label: $label)';
}
