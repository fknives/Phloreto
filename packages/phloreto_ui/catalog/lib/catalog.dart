import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'directories.dart';

class PhloretoUiCatalog extends StatelessWidget {
  const PhloretoUiCatalog({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = WidgetbookTheme(name: 'Dark', data: AppTheme.dark);
    final light = WidgetbookTheme(name: 'Light', data: AppTheme.light);

    return Widgetbook.material(
      directories: buildDirectories(),
      themeMode: ThemeMode.dark,
      addons: [
        MaterialThemeAddon(themes: [dark, light], initialTheme: dark),
        TextScaleAddon(min: 0.5, max: 3, divisions: 10, initialScale: 1),
      ],
    );
  }
}
