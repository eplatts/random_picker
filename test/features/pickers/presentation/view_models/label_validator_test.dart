import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/pickers/presentation/view_models/label_validator.dart';

void main() {
  test('rejects an empty label', () {
    expect(validateLabel(''), isNotNull);
  });

  test('rejects a whitespace-only label', () {
    expect(validateLabel('   '), isNotNull);
  });

  test('accepts a normal label', () {
    expect(validateLabel('Dinner spots'), isNull);
  });

  test('accepts a label at exactly the max length', () {
    expect(validateLabel('a' * kLabelMaxLength), isNull);
  });

  test('rejects a label over the max length', () {
    expect(validateLabel('a' * (kLabelMaxLength + 1)), isNotNull);
  });

  test('trims surrounding whitespace before checking length', () {
    final padded = '  ${'a' * kLabelMaxLength}  ';
    expect(validateLabel(padded), isNull);
  });
}
