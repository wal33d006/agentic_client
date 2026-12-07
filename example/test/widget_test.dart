import 'package:a2ui_core/a2ui_core.dart';
import 'package:a2ui_flutter/a2ui_flutter.dart';
import 'package:example/catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late MessageProcessor<ComponentImplementation> processor;
  late List<A2uiRendererAction> actions;

  setUp(() {
    actions = [];
    processor = MessageProcessor<ComponentImplementation>(
      catalogs: [buildExampleCatalog()],
      defaultVersion: A2uiProtocolVersion.v0_9,
      validationConfig: ValidationConfig.relaxed,
    );
    processor.model.onAction.subscribe(actions.add);
  });

  tearDown(() => processor.dispose());

  Future<void> render(WidgetTester tester, String surfaceId, List<Map<String, Object?>> components) async {
    SurfaceModel<ComponentImplementation>? surface;
    processor.model.onSurfaceCreated.subscribe((created) => surface = created);
    processor.processMessages([
      {
        'version': 'v0.9',
        'createSurface': {'surfaceId': surfaceId, 'catalogId': exampleCatalogId},
      },
      {
        'version': 'v0.9',
        'updateComponents': {'surfaceId': surfaceId, 'components': components},
      },
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: A2uiSurface(surface: surface!)),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders custom components with literal and bound values', (tester) async {
    await render(tester, 'stats', [
      {
        'id': 'root',
        'component': 'Row',
        'children': ['s1', 'w1'],
      },
      {'id': 's1', 'component': 'Stat', 'label': 'Orders', 'value': '1,284'},
      {
        'id': 'w1',
        'component': 'WeatherTile',
        'city': 'Lahore',
        'temperature': {'path': '/temp'},
        'condition': 'sunny',
      },
    ]);
    processor.processMessages({
      'version': 'v0.9',
      'updateDataModel': {'surfaceId': 'stats', 'path': '/temp', 'value': '31°C'},
    });
    await tester.pump();

    expect(find.text('1,284'), findsOneWidget);
    expect(find.text('Lahore'), findsOneWidget);
    expect(find.text('31°C'), findsOneWidget);
  });

  testWidgets('custom component actions carry the pending_action shape', (tester) async {
    await render(tester, 'food', [
      {
        'id': 'root',
        'component': 'RestaurantList',
        'restaurants': [
          {'id': 'r1', 'name': 'Karachi Grill', 'cuisine': 'BBQ', 'rating': '4.6'},
        ],
      },
    ]);

    await tester.tap(find.text('Karachi Grill'));
    await tester.pump();

    expect(actions, hasLength(1));
    final json = actions.single.toJson();
    expect(json['name'], 'selectRestaurant');
    expect(json['surfaceId'], 'food');
    expect(json['sourceComponentId'], 'root');
    expect(json['context'], {'restaurant_id': 'r1'});
  });
}
