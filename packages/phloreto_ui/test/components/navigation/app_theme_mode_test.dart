import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

void main() {
  test('Given each theme mode When its icon is requested Then the matching AppIcon is returned', () {
    expect(AppThemeMode.icon(ThemeMode.system), AppIcons.brightnessAuto);
    expect(AppThemeMode.icon(ThemeMode.light), AppIcons.lightMode);
    expect(AppThemeMode.icon(ThemeMode.dark), AppIcons.darkMode);
  });
}
