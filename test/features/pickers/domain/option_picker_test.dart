import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/pickers/domain/option_picker.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';

List<PickerOption> _options(int count) => [
  for (var i = 1; i <= count; i++)
    PickerOption(id: i, pickerId: 1, label: 'Option $i'),
];

void main() {
  group('canPickFrom', () {
    test('requires at least two options', () {
      expect(canPickFrom(0), isFalse);
      expect(canPickFrom(1), isFalse);
      expect(canPickFrom(2), isTrue);
      expect(canPickFrom(10), isTrue);
    });
  });

  group('pickRandomOption', () {
    test('throws with fewer than two options', () {
      expect(() => pickRandomOption(const [], Random(1)), throwsArgumentError);
      expect(
        () => pickRandomOption(_options(1), Random(1)),
        throwsArgumentError,
      );
    });

    test('returns a member of the list', () {
      final options = _options(5);
      final random = Random(7);
      for (var i = 0; i < 100; i++) {
        expect(options, contains(pickRandomOption(options, random)));
      }
    });

    test('is deterministic for a given seed', () {
      final options = _options(6);
      final first = Random(42);
      final second = Random(42);
      for (var i = 0; i < 50; i++) {
        expect(
          pickRandomOption(options, first),
          pickRandomOption(options, second),
        );
      }
    });

    test('selects uniformly across options', () {
      final options = _options(4);
      final random = Random(2024);
      const picks = 8000;
      final counts = <int, int>{for (final o in options) o.id: 0};

      for (var i = 0; i < picks; i++) {
        final picked = pickRandomOption(options, random);
        counts[picked.id] = counts[picked.id]! + 1;
      }

      const expected = picks / 4;
      for (final count in counts.values) {
        // Seeded, so deterministic; ±10% is far wider than sampling noise.
        expect(count, inInclusiveRange(expected * 0.9, expected * 1.1));
      }
    });

    test('can reach the first and last option', () {
      final options = _options(3);
      final seen = <int>{};
      final random = Random(5);
      for (var i = 0; i < 200; i++) {
        seen.add(pickRandomOption(options, random).id);
      }
      expect(seen, {1, 2, 3});
    });
  });
}
