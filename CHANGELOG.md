## 2.0.0

* Migrate from the discontinued `genui` package to `a2ui_core` 0.10 and
  `a2ui_flutter` 0.6. The A2UI wire format (v0.9) and AG-UI behaviour are
  unchanged, so existing backends keep working.
* Move to `material_ui` from `package:flutter/material.dart`.
* Require Flutter 3.47.0+ (Dart 3.13.0+).

### Breaking changes

* `AguiChat.catalog` is now an a2ui_flutter `CatalogImplementation` instead
  of a genui `Catalog`. Build it with `ComponentImplementation`s, and put the
  v0.9 basic components you need (`BasicComponents` from
  `package:a2ui_flutter/v0_9/basic_catalog.dart`) in the same catalog.
* `AgUiTransport` no longer implements genui's `Transport`. Send turns with
  `sendText(String)` and surface actions with `sendAction(A2uiRendererAction)`
  instead of `sendRequest(ChatMessage)`. `incomingMessages` now emits A2UI
  v0.9 message maps for a `MessageProcessor` instead of genui `A2uiMessage`s.
* Custom components send actions with `node.context?.dispatchAction(...)`
  instead of genui's `UserActionEvent`.
* `AguiChat` is now built with `material_ui` instead of
  `package:flutter/material.dart`, and must sit under a `material_ui`
  `MaterialApp` / `Scaffold`. Inside an app that still uses
  `package:flutter/material.dart` it throws "No Material widget found" and
  ignores the app's theme. `MaterialUiCompatibilityBridge` does not help here:
  it only bridges legacy widgets inside a `material_ui` app. Migrate the app
  first with `dart fix --apply --code=migrate_design_widgets`.
* The minimum SDK is now Flutter 3.47.0 (Dart 3.13.0), which `material_ui` and
  `a2ui_flutter` require.

## 1.0.0

* Stable version

## 0.0.13

* Add custom event for approval step

## 0.0.12

* Add gif example to readme

## 0.0.11

* Collapsed non-user AGUI events in a dropdown

## 0.0.10

* Removed unused import

## 0.0.9

* Removed unnecessary tags, update examples

## 0.0.8

* Update docs

## 0.0.7

* Added support for shared state between agent and UI

## 0.0.6

* Added inline AGUI events to UI

## 0.0.5

* Added support for standard AGUI backends

## 0.0.4

* Updated design

## 0.0.3

* Updated dart sdk version

## 0.0.2

* Updated readme

## 0.0.1

* Dart chat client for rendering Flutter widgets over A2UI protocol leveraging AGUI streaming  
