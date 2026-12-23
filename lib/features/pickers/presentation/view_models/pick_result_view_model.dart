import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/domain/option_picker.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';

/// Source of randomness for picks; override with a seeded [Random] in tests.
final Provider<Random> randomProvider = Provider<Random>((ref) => Random());

/// Holds the id of the option most recently picked for one picker.
///
/// Only the id is stored so the screen always renders the option's current
/// label, and the result disappears if that option is deleted.
class PickResultNotifier extends Notifier<int?> {
  PickResultNotifier(this.pickerId);

  final int pickerId;

  @override
  int? build() => null;

  /// Picks one of [options] at random and returns it, or returns `null`
  /// (leaving the current result untouched) if there are too few options.
  PickerOption? pick(List<PickerOption> options) {
    if (!canPickFrom(options.length)) {
      return null;
    }
    final picked = pickRandomOption(options, ref.read(randomProvider));
    state = picked.id;
    return picked;
  }
}

final pickResultProvider =
    NotifierProvider.family<PickResultNotifier, int?, int>(
      PickResultNotifier.new,
    );
