import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/utils/text_match.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';

/// Search state for one screen: `null` while search is closed, otherwise the
/// current query (empty right after opening).
class SearchViewModel extends Notifier<String?> {
  @override
  String? build() => null;

  void open() => state ??= '';

  void update(String query) => state = query;

  void close() => state = null;
}

/// Search on the Home screen (filters pickers by name).
final NotifierProvider<SearchViewModel, String?> homeSearchProvider =
    NotifierProvider.autoDispose<SearchViewModel, String?>(
  SearchViewModel.new,
);

/// Search on the picker detail screen (filters options by label). Auto-disposes
/// when the screen is left, so each visit starts with search closed.
final NotifierProvider<SearchViewModel, String?> optionSearchProvider =
    NotifierProvider.autoDispose<SearchViewModel, String?>(
  SearchViewModel.new,
);

/// The pickers whose name matches [query], in their original order.
List<PickerSummary> filterPickerSummaries(
  List<PickerSummary> summaries,
  String query,
) =>
    [
      for (final summary in summaries)
        if (matchesQuery(summary.picker.name, query)) summary,
    ];

/// The options whose label matches [query], in their original order.
List<PickerOption> filterOptions(List<PickerOption> options, String query) => [
      for (final option in options)
        if (matchesQuery(option.label, query)) option,
    ];
