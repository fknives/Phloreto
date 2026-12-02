import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'directories.dart';

class PhloretoWidgetbook extends StatelessWidget {
  const PhloretoWidgetbook({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = WidgetbookTheme(name: 'Dark', data: AppTheme.dark);
    final light = WidgetbookTheme(name: 'Light', data: AppTheme.light);

    return Widgetbook.material(
      directories: buildDirectories(),
      themeMode: ThemeMode.dark,
      addons: [
        LocalizationAddon(
          locales: const [Locale('en'), Locale('hu')],
          localizationsDelegates: const [
            LanguageDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
        MaterialThemeAddon(themes: [dark, light], initialTheme: dark),
        ViewportAddon([
          ViewportData(name: 'Desktop 720×480', width: 720, height: 480, pixelRatio: 1, platform: TargetPlatform.linux),
          ViewportData(
            name: 'Desktop 1024×768',
            width: 1024,
            height: 768,
            pixelRatio: 1,
            platform: TargetPlatform.linux,
          ),
          ViewportData(
            name: 'Desktop 1280×800',
            width: 1280,
            height: 800,
            pixelRatio: 1,
            platform: TargetPlatform.linux,
          ),
          ViewportData(
            name: 'Desktop 1600×900',
            width: 1600,
            height: 900,
            pixelRatio: 1,
            platform: TargetPlatform.linux,
          ),
        ]),
        TextScaleAddon(min: 0.9, max: 3, divisions: 4, initialScale: 1),
      ],
    );
  }
}
