# Phloreto UI Catalog

The Widgetbook catalog for the Phloreto design system. It depends only on [`phloreto_ui`](../) and `widgetbook`.

```bash
cd packages/phloreto_ui/catalog
flutter run -d linux     # or -d macos / -d windows
```

The app-screen catalog lives in [`widgetbook/`](../../../widgetbook).

## Sections

- **Foundations** — palette, typography, responsive layout metrics, radii, icons, brand mark.
- **Components** — buttons, navigation, panels/meters, chips/badges/errors, inputs, media, spinner.

## Addons

- Theme: light and dark.
- Text scale: 0.9–1.3.

Use component knobs for layout modes such as compact/full rails. 
The root screen  catalog owns the viewport addon because real pages respond to window width.

## Fixtures

`lib/fixtures/fixtures.dart` owns the mock image paths and `MockImageResolver`.
`assets/mock/` contains:

- `Fatal_Error_2020.jpg`
- `Fatal_Error_2020.face1.jpg`
- `Fatal_Error_2020.face2.jpg`
- `Fatal_Error_2020.face3.jpg`

## Tests

```bash
cd packages/phloreto_ui/catalog
flutter test
```
