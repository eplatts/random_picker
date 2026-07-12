import 'package:random_picker/features/pickers/domain/picker.dart';

/// A picker together with how many options it holds, for list display.
class PickerSummary {
  const PickerSummary({required this.picker, required this.optionCount});

  final Picker picker;
  final int optionCount;

  @override
  bool operator ==(Object other) =>
      other is PickerSummary &&
      other.picker == picker &&
      other.optionCount == optionCount;

  @override
  int get hashCode => Object.hash(picker, optionCount);

  @override
  String toString() => 'PickerSummary($picker, $optionCount options)';
}
