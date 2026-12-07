import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:a2ui_flutter/v0_9/basic_catalog.dart' as v0_9;
import 'package:agentic_client/agentic_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the empty state until the first message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AguiChat(
            baseUrl: 'http://localhost:0',
            catalog: CatalogImplementation(id: 'test.catalog', components: [v0_9.BasicComponents.text]),
            emptyStateTitle: 'What would you like to build?',
            emptyStateSendButtonLabel: 'Create',
          ),
        ),
      ),
    );

    expect(find.text('What would you like to build?'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });
}
