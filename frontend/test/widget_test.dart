import 'package:flutter_test/flutter_test.dart';
import 'package:foodsave/main.dart';

void main() {
  testWidgets('FoodSave application test',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FoodSaveApp());

    expect(find.text('FoodSave'), findsOneWidget);
  });
}