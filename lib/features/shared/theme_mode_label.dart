import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';

/// User-facing copy for theme-mode controls.
String themeModeLabel(En l, ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => l.themeSystem,
    ThemeMode.light => l.themeLight,
    ThemeMode.dark => l.themeDark,
  };
}
