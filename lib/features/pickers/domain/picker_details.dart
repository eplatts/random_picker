import 'package:random_picker/features/pickers/domain/picker.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';

/// A picker together with all of its options, for the detail screen.
class PickerDetails {
  const PickerDetails({required this.picker, required this.options});

  final Picker picker;
  final List<PickerOption> options;

  @override
  String toString() => 'PickerDetails($picker, ${options.length} options)';
}
