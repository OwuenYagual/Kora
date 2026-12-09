import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kora/main.dart' as app;
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('The entry point mounts the application', (tester) async {
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(pathProvider, null));

    app.main();
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
