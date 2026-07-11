import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:random_picker/app/app.dart';

void main() {
  testWidgets('app starts and shows the home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: RandomPickerApp()));

    expect(find.text('Random Picker'), findsOneWidget);
    expect(find.text('Your pickers will appear here'), findsOneWidget);
  });
}
