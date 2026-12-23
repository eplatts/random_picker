import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/core/utils/text_match.dart';

void main() {
  test('an empty or blank query matches everything', () {
    expect(matchesQuery('Sushi', ''), isTrue);
    expect(matchesQuery('Sushi', '   '), isTrue);
  });

  test('matches substrings ignoring case', () {
    expect(matchesQuery('Dinner Spots', 'dinner'), isTrue);
    expect(matchesQuery('Dinner Spots', 'SPOT'), isTrue);
    expect(matchesQuery('Dinner Spots', 'er sp'), isTrue);
  });

  test('ignores whitespace around the query', () {
    expect(matchesQuery('Sushi', '  sushi '), isTrue);
  });

  test('does not match unrelated text', () {
    expect(matchesQuery('Sushi', 'tacos'), isFalse);
  });
}
