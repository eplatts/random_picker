import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/features/pickers/data/drift_picker_repository.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';

/// The home screen's view model: the current pickers with option counts,
/// re-emitting whenever the underlying data changes.
///
/// The view watches the resulting [AsyncValue] and renders its
/// loading, error, or data state. Commands (create, rename, delete)
/// arrive with PBI-4.
final StreamProvider<List<PickerSummary>> pickerSummariesProvider =
    StreamProvider<List<PickerSummary>>(
  (ref) => ref.watch(pickerRepositoryProvider).watchPickers(),
);
