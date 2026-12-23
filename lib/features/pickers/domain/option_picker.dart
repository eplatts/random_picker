import 'dart:math';

import 'package:random_picker/features/pickers/domain/picker_option.dart';

/// A picker needs at least this many options for a pick to be meaningful.
const int minOptionsToPick = 2;

/// Whether [optionCount] options are enough to run a pick.
bool canPickFrom(int optionCount) => optionCount >= minOptionsToPick;

/// Selects one of [options] uniformly at random.
///
/// Takes the [Random] as a parameter so tests can seed it.
PickerOption pickRandomOption(List<PickerOption> options, Random random) {
  if (!canPickFrom(options.length)) {
    throw ArgumentError.value(
      options.length,
      'options.length',
      'at least $minOptionsToPick options are required to pick',
    );
  }
  return options[random.nextInt(options.length)];
}
