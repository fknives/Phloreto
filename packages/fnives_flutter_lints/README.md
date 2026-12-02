# fnives_flutter_lints

Local analyzer-plugin lints for my Flutter projects. 
It uses the native  Dart analyzer plugin system, so it runs in the IDE and in `dart analyze` without `custom_lint` or a separate CLI.

## Requirements

- Dart 3.13 or newer
- Flutter 3.47 or newer for Flutter projects

## Install

Add the plugin to the **top-level** `plugins:` section of `analysis_options.yaml`.

```yaml
plugins:
  fnives_flutter_lints:
    path: /absolute/path/to/fnives_flutter_lints
    diagnostics:
      prefer_flex_spacing: true
```

`path` can point at a checkout of this package. For a shared setup, the plugin  can also be referenced from a private pub or git source.

Restart the Dart analysis server after changing the `plugins:` block.

## Rules

### `prefer_flex_spacing`

Flags `Row` and `Column` layouts that use empty `SizedBox` widgets as uniform gaps when the same result can be expressed with the flex `spacing` argument.

```dart
// Bad
Row(
  children: [
    const Icon(Icons.person),
    const SizedBox(width: 8),
    const Text('Person'),
  ],
)

// Good
Row(
  spacing: 8,
  children: [
    const Icon(Icons.person),
    const Text('Person'),
  ],
)
```

The rule handles:

- flat child lists with uniform direct `SizedBox` gaps,
- conditional spreads containing a flat sequence of children and gaps, including groups in the middle of the list,
- `if`/`else if` branches, checked one branch at a time,
- multiple independent conditional spreads.

Suppress a diagnostic with the plugin-qualified name:

```dart
// ignore: fnives_flutter_lints/prefer_flex_spacing
```

## CLI note

On **Flutter 3.47.x**, `flutter analyze` can exit before analyzer-plugin  diagnostics are reported;
`dart analyze` reports all built-in and plugin diagnostics. Run: `dart analyze`

This is fixed in Flutter 3.50 and later.

## Development

The tests read the two fixtures:

- `test/fixtures/prefer_flex_spacing_row_cases.dart`
- `test/fixtures/prefer_flex_spacing_column_cases.dart`

Each test analyses the relevant fixture and checks only the diagnostics inside the named function. 
The `expect` comments document the intended result.

To run with coverage use `fvm dart run coverage:test_with_coverage` Then `genhtml coverage/lcov.info -o coverage/html`
