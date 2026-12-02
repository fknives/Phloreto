# Phloreto Widgetbook

The app-screen catalog for Phloreto. The design-system catalog lives with the
design system in [`packages/phloreto_ui/catalog`](../packages/phloreto_ui/catalog).

```bash
cd widgetbook
flutter run -d linux     # or -d macos / -d windows
```

## Sections

- **Screens** — the app's routed screens as they are built.

## Addons

- Theme: light and dark. Both modes are first-class.
- Viewport: 720×480, 1024×768, 1280×800, 1600×900.
- Text scale: 0.9–1.3.
- Localization: English and Hungarian.

## Fixtures

`lib/fixtures/fixtures.dart` owns the app fixtures: mock photos, avatars, people, library snapshots and seeded repositories.

`assets/mock/` holds the images. 
`MockImageResolver` maps a library-relative path  to the matching asset. 
The mock set is built from `Fatal_Error_2020.jpg` plus  three face crops:

- `Fatal_Error_2020.jpg`
- `Fatal_Error_2020.face1.jpg`
- `Fatal_Error_2020.face2.jpg`
- `Fatal_Error_2020.face3.jpg`

Screens that are wired to repositories use fakes or seeded blocs so every state is deterministic.
The catalog must not open storage or start the detector; pass  fakes instead.

## Tests

```bash
cd widgetbook
flutter test
```
