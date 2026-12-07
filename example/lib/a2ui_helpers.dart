/// Small helpers shared by the example's custom A2UI components.
library;

import 'package:a2ui_core/a2ui_core.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

/// A property that is either a literal list of [items] or a path binding
/// (`{"path": "/items"}`) into the surface's data model.
Schema dynamicList(Schema items) => S.combined(
  anyOf: [
    S.list(items: items),
    CommonSchemas.dataBinding,
  ],
);

/// Dispatches an action named [name] from [node], as if the agent had given
/// the component an `{"event": {"name": ..., "context": ...}}` action.
/// `AguiChat` forwards it to the backend as `forwarded_props.pending_action`.
void dispatchNamedAction(ComponentNode<Object?> node, String name, [Map<String, Object?>? context]) {
  node.context?.dispatchAction({
    'event': {'name': name, 'context': ?context},
  });
}
