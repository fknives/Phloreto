import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/app/app.dart';

void main() {
  testWidgets('Given the app starts When it boots Then the folder picker is shown', (tester) async {
    await tester.pumpWidget(const PhloretoApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Phloreto'), findsOneWidget);
    expect(find.text('Select folder…'), findsOneWidget);
  });
}
