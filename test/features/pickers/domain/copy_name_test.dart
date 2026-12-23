import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/pickers/domain/copy_name.dart';
import 'package:random_picker/features/pickers/domain/label_limits.dart';

void main() {
  test('first copy is "<name> copy"', () {
    expect(nextCopyName('Dinner', ['Dinner']), 'Dinner copy');
  });

  test('numbers the copy when the name is taken', () {
    expect(
      nextCopyName('Dinner', ['Dinner', 'Dinner copy']),
      'Dinner copy 2',
    );
    expect(
      nextCopyName('Dinner', ['Dinner', 'Dinner copy', 'Dinner copy 2']),
      'Dinner copy 3',
    );
  });

  test('reuses the first free number after a deletion', () {
    expect(
      nextCopyName('Dinner', ['Dinner', 'Dinner copy', 'Dinner copy 3']),
      'Dinner copy 2',
    );
  });

  test('duplicating a copy does not stack "copy copy"', () {
    expect(
      nextCopyName('Dinner copy', ['Dinner', 'Dinner copy']),
      'Dinner copy 2',
    );
    expect(
      nextCopyName('Dinner copy 2', ['Dinner', 'Dinner copy', 'Dinner copy 2']),
      'Dinner copy 3',
    );
  });

  test('comparison ignores case', () {
    expect(nextCopyName('Dinner', ['DINNER COPY']), 'Dinner copy 2');
  });

  test('a picker literally named "copy" keeps its name as the base', () {
    expect(nextCopyName('copy', ['copy']), 'copy copy');
  });

  test('shortening never splits an emoji', () {
    // 49 letters + one emoji (2 UTF-16 units): the 45-unit cut for " copy"
    // lands on a letter, so also test a cut that lands mid-emoji.
    final name = '${'a' * 44}😀${'b' * 10}';
    final copy = nextCopyName(name, [name]);

    expect(copy.length, lessThanOrEqualTo(kLabelMaxLength));
    expect(copy.endsWith(' copy'), isTrue);
    // No lone surrogate anywhere in the result.
    expect(
      copy.runes.every((r) => r < 0xD800 || r > 0xDFFF),
      isTrue,
    );
    expect(copy.startsWith('a' * 44), isTrue);
  });

  test('long names are shortened so the suffix is never cut off', () {
    final long = 'a' * kLabelMaxLength;

    final first = nextCopyName(long, [long]);
    expect(first.length, kLabelMaxLength);
    expect(first.endsWith(' copy'), isTrue);

    final second = nextCopyName(long, [long, first]);
    expect(second.length, kLabelMaxLength);
    expect(second.endsWith(' copy 2'), isTrue);
  });
}
