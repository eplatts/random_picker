import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/presentation/view_models/pick_result_view_model.dart';

/// A [Random] that always yields the same index, for exact assertions.
class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final int value;

  @override
  int nextInt(int max) => value;

  @override
  bool nextBool() => throw UnimplementedError();

  @override
  double nextDouble() => throw UnimplementedError();
}

List<PickerOption> _options(int count) => [
  for (var i = 1; i <= count; i++)
    PickerOption(id: i, pickerId: 1, label: 'Option $i'),
];

void main() {
  ProviderContainer containerWith(Random random) {
    final container = ProviderContainer(
      overrides: [randomProvider.overrideWithValue(random)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('starts with no result', () {
    final container = containerWith(Random(1));
    expect(container.read(pickResultProvider(1)), isNull);
  });

  test('pick stores the id of the chosen option', () {
    final container = containerWith(_FixedRandom(2));

    final picked = container
        .read(pickResultProvider(1).notifier)
        .pick(_options(3));

    expect(picked!.id, 3);
    expect(container.read(pickResultProvider(1)), 3);
  });

  test('picking again replaces the previous result', () {
    final container = containerWith(Random(11));
    final notifier = container.read(pickResultProvider(1).notifier);
    final options = _options(5);

    final ids = <int>{};
    for (var i = 0; i < 30; i++) {
      final picked = notifier.pick(options)!;
      expect(container.read(pickResultProvider(1)), picked.id);
      ids.add(picked.id);
    }
    expect(ids.length, greaterThan(1));
  });

  test('pick does nothing with fewer than two options', () {
    final container = containerWith(Random(1));
    final notifier = container.read(pickResultProvider(1).notifier);

    expect(notifier.pick(const []), isNull);
    expect(notifier.pick(_options(1)), isNull);
    expect(container.read(pickResultProvider(1)), isNull);
  });

  test('a failed pick keeps the previous result', () {
    final container = containerWith(_FixedRandom(0));
    final notifier = container.read(pickResultProvider(1).notifier)
      ..pick(_options(2));

    expect(notifier.pick(_options(1)), isNull);
    expect(container.read(pickResultProvider(1)), 1);
  });

  test('results are tracked per picker', () {
    final container = containerWith(_FixedRandom(1));
    container.read(pickResultProvider(1).notifier).pick(_options(2));

    expect(container.read(pickResultProvider(1)), 2);
    expect(container.read(pickResultProvider(2)), isNull);
  });
}
