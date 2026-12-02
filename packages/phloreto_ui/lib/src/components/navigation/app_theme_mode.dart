import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

/// Shared icon for theme-mode controls.
abstract final class AppThemeMode {
  static IconData icon(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => AppIcons.brightnessAuto,
      ThemeMode.light => AppIcons.lightMode,
      ThemeMode.dark => AppIcons.darkMode,
    };
  }
}
