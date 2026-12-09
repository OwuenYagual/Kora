import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/main.dart' as app;

void main() {
  testWidgets('The entry point mounts the application', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.byType(WidgetsApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
