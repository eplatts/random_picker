import 'package:random_picker/features/pickers/domain/label_limits.dart';

export 'package:random_picker/features/pickers/domain/label_limits.dart'
    show kLabelMaxLength;

/// Validates a short text label, returning an error message or `null` if
/// valid.
///
/// Shared by picker names and option labels — both follow the same rule.
String? validateLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return 'Enter a name';
  }
  if (trimmed.length > kLabelMaxLength) {
    return 'Must be $kLabelMaxLength characters or fewer';
  }
  return null;
}
