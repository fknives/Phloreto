import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Icon vocabulary used by the Phloreto design system.
abstract final class AppIcons {
  static const arrowBack = Symbols.arrow_back_rounded;
  static const translate = Symbols.translate_rounded;
  static const brightnessAuto = Symbols.brightness_auto_rounded;
  static const lightMode = Symbols.light_mode_rounded;
  static const darkMode = Symbols.dark_mode_rounded;
  static const error = Symbols.error_rounded;
  static const moreHoriz = Symbols.more_horiz_rounded;
  static const info = Symbols.info_rounded;
  static const checkCircle = Symbols.check_circle_rounded;
  static const warning = Symbols.warning_rounded;
  static const search = Symbols.search_rounded;
  static const close = Symbols.close_rounded;
  static const merge = Symbols.merge_rounded;
  static const brokenImage = Symbols.broken_image_rounded;
  static const radioButtonUnchecked = Symbols.radio_button_unchecked_rounded;
  static const pushPin = Symbols.push_pin_rounded;

  /// Every icon in the vocabulary, with the Material Symbol name for display.
  static const all = <(String, IconData)>[
    ('arrow_back', arrowBack),
    ('translate', translate),
    ('brightness_auto', brightnessAuto),
    ('light_mode', lightMode),
    ('dark_mode', darkMode),
    ('error', error),
    ('more_horiz', moreHoriz),
    ('info', info),
    ('check_circle', checkCircle),
    ('warning', warning),
    ('search', search),
    ('close', close),
    ('merge', merge),
    ('broken_image', brokenImage),
    ('radio_button_unchecked', radioButtonUnchecked),
    ('push_pin', pushPin),
  ];
}
