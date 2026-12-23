import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/features/pickers/domain/picker.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/search_view_model.dart';

PickerSummary _summary(int id, String name) => PickerSummary(
      picker: Picker(id: id, name: name, createdAt: DateTime(2026)),
      optionCount: 0,
    );

PickerOption _option(int id, String label) =>
    PickerOption(id: id, pickerId: 1, label: label);

void main() {
  group('SearchViewModel', () {
    late ProviderContainer container;
    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(homeSearchProvider, (_, _) {});
    });

    test('starts closed', () {
      expect(container.read(homeSearchProvider), isNull);
    });

    test('open starts with an empty query', () {
      container.read(homeSearchProvider.notifier).open();
      expect(container.read(homeSearchProvider), '');
    });

    test('open keeps an existing query', () {
      container.read(homeSearchProvider.notifier)
        ..open()
        ..update('din')
        ..open();
      expect(container.read(homeSearchProvider), 'din');
    });

    test('close discards the query', () {
      container.read(homeSearchProvider.notifier)
        ..open()
        ..update('din')
        ..close();
      expect(container.read(homeSearchProvider), isNull);
    });
  });

  test('filterPickerSummaries keeps matches in their original order', () {
    final summaries = [
      _summary(1, 'Dinner spots'),
      _summary(2, 'Movies'),
      _summary(3, 'Late dinner'),
    ];

    final result = filterPickerSummaries(summaries, 'DINNER');

    expect(result.map((s) => s.picker.id), [1, 3]);
    expect(filterPickerSummaries(summaries, ''), summaries);
    expect(filterPickerSummaries(summaries, 'zzz'), isEmpty);
  });

  test('filterOptions matches on label', () {
    final options = [_option(1, 'Sushi'), _option(2, 'Tacos')];

    expect(filterOptions(options, 'tac').map((o) => o.id), [2]);
    expect(filterOptions(options, ''), options);
  });
}
