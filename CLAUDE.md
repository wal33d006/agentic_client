# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

`agentic_client` is a **published Flutter package** (pub.dev, currently `2.0.0`). It exposes a single drop-in chat widget, `AguiChat`, that talks to any [AG-UI](https://docs.ag-ui.com)-compatible agent backend over HTTP and renders the agent's generative-UI surfaces ([A2UI v0.9](https://a2ui.org)) inline, using an [a2ui_flutter](https://pub.dev/packages/a2ui_flutter) `CatalogImplementation` of Flutter widgets the host app supplies. Widgets come from `package:material_ui` (not `flutter/material.dart`).

It is a library, not an app — the runnable demo lives in `/example`.

## Commands

```sh
flutter pub get                 # install deps (run in repo root and in example/)
flutter analyze                 # lint (flutter_lints via analysis_options.yaml)
dart format .                   # format (page_width: 120 is set in analysis_options.yaml; pana checks it)
flutter test                    # run package tests (example/ has catalog tests too)
flutter test test/agentic_client_test.dart --plain-name 'name of test'   # single test

# Run the example app against a backend (defaults to http://localhost:8123):
cd example && flutter run --dart-define=AGENT_URL=http://localhost:8123
```

Releasing: bump `version` in `pubspec.yaml` and add a matching `## x.y.z` entry to `CHANGELOG.md` (these are the two files touched on every release; see git history).

## Architecture

The whole package is two source files plus a barrel (`lib/agentic_client.dart`, which exports only `AguiChat` and `AgUiTransport`).

### `lib/src/agui_chat.dart` — `AguiChat` widget (the public surface)

A `StatefulWidget` that owns, for its lifetime:

- `MessageProcessor<ComponentImplementation>(catalogs: [catalog], defaultVersion: v0_9, validationConfig: ValidationConfig.relaxed)` (a2ui_core) — applies A2UI messages and holds each `SurfaceModel`. Relaxed validation because agents split a surface over several ops.
- `AgUiTransport` — the transport (see below).

It subscribes to `processor.model.onSurfaceCreated/onSurfaceDeleted/onAction/onError`, keeps a flat `List<_ChatItem>` log (`_UserBubble` / `_AssistantBubble` / `_SurfaceItem` / `_EventGroup` / `_InterruptItem`) and renders it as a `ListView`, each surface via `A2uiSurface`. Key non-obvious details:

- **Waiting state is a run counter.** `_run(future)` wraps every `sendText` / `sendAction` / `resume` call; the loader shows while any run is in flight. (A click that only triggers `updateDataModel` ops creates no surface, so waiting can't be inferred from surface events.)
- Agent events (when `showAgentEvents: true`) are coalesced into the trailing `_EventGroup` so each batch renders as one collapsible row, not a wall of grey lines.
- **Interrupts.** A backend `interrupt(...)` arrives on `_transport.interrupts`, adds an `_InterruptItem`, and is answered via `_transport.resume(...)`.
- A2UI processing errors are caught in the widget and shown via `describeA2uiFailure` (defined in the transport file, not exported).
- All visuals read from `Theme.of(context)` — no package-side color opinions; drop it in any themed `MaterialApp`.

### `lib/src/agui_transport.dart` — `AgUiTransport`

This is where the protocol lives. It wraps `ag_ui`'s `AgUiClient`, POSTs each turn to `"$baseUrl/"` (trailing slash is deliberate — the backend mounts the graph at root), and consumes the AG-UI event stream, translating it into `incomingText` and `incomingMessages` (A2UI v0.9 message maps, tagged `version: "v0.9"`, for `MessageProcessor.processMessages`). Things to know before editing:

- **The backend is stateless across requests.** `_history` (the full list of `ag_ui.Message`s) is replayed on every turn, and the mirrored `state` is round-tripped back as `SimpleRunAgentInput.state`. Never mutate `_state` locally — the backend is the source of truth.
- **A2UI ops have two ingest paths** (both land in `_emitA2uiOpsFromJsonString`):
  1. **Tool-result envelope** (always on): ops arrive in `TOOL_CALL_RESULT.content` under an `a2ui_operations` array (the CopilotKit convention).
  2. **Ghost tool-call args** (`uiRenderToolNames`): for those tool names, the `TOOL_CALL_ARGS` JSON *is* the A2UI payload; the client emits it and synthesizes a `ToolMessage` back into `_history` so the next turn sees the call as resolved. `_consumedToolCallIds` dedupes so a later `TOOL_CALL_RESULT` for the same call isn't rendered twice.
- **Shared state** is mirrored via `STATE_SNAPSHOT` (full reset) and `STATE_DELTA` (RFC 6902 JSON Patch). The JSON Patch applier (`_applyJsonPatch` and the `_setAt`/`_removeAt`/`_getAt` JSON-Pointer helpers) is a small hand-rolled implementation inside this file — no external dependency.
- **UI interactions are out-of-band, not chat messages.** A catalog `Button` tap (or a custom component's `node.context?.dispatchAction(...)`) emits an `A2uiRendererAction` on `processor.model.onAction`; `sendAction` packs `action.toJson()` into `forwarded_props.pending_action` instead of appending it to `_history`. The backend's pre-LLM node reads `state["pending_action"]`.
- **Human-in-the-loop interrupts.** When the backend graph calls LangGraph's `interrupt(value)` the run pauses and `ag_ui_langgraph` emits a `CUSTOM` AG-UI event named `on_interrupt`. The transport's `custom` case pushes that payload onto the `interrupts` stream; `resume(decision)` continues the paused graph by POSTing `forwarded_props.command.resume` (NOT a new chat message). `sendText`, `sendAction` and `resume` all funnel through `_buildInput` and the shared `_consumeRun(input)` loop. The widget renders an approval card from the payload and calls `resume({'approved': true|false})`.
- `_diagnoseBadOp` surfaces the agent's three most common A2UI mistakes (using `type` instead of `component`, nesting props under `props`, snake_case component names) as chat bubbles — keep it in sync if the wire format changes.
- Extensive `debugPrint('[agui] …')` tracing throughout — the main observability tool when debugging a backend conversation.

### The contract with the agent backend

The agent must know the exact A2UI wire format. `catalogDescription` (passed by the host app) is shipped to the agent on every request via the AG-UI `context` field, and the backend writes it to `state.copilotkit.context`. **`example/lib/catalog.dart` (`exampleCatalogDescription`) is the canonical, fully-worked spec of that wire format** — component shapes, `pending_action` names, path bindings, and the counter/cart/restaurant interaction flows. Read it to understand what the backend and the catalog widgets must agree on. The custom components there (`ProductCard`, `WeatherTile`, `Stat`, plus cart/restaurant flows) are the reference for how host apps write `ComponentImplementation`s: `CommonSchemas.dynamicString` / `dynamicList` props read via `props.string(...)` / `props.list(...)`, and named actions via `dispatchNamedAction` (`example/lib/a2ui_helpers.dart`). A v0.9 surface uses exactly one catalog, so the example catalog includes the basic components it needs alongside the custom ones.

## Dependencies

Built directly on `ag_ui` (AG-UI transport/event types), `a2ui_core` (`MessageProcessor`, `SurfaceModel`, `A2uiRendererAction`, schemas), `a2ui_flutter` (`A2uiSurface`, `ComponentImplementation`, `CatalogImplementation`, v0.9 `BasicComponents`) and `material_ui`. These replaced the discontinued `genui` in 2.0.0. Note that `a2ui_flutter` 0.6 itself still uses legacy `flutter/material.dart` widgets.
