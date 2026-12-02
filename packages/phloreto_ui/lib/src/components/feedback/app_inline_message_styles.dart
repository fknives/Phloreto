import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppInlineMessageTone { info, success, warning, danger }

@immutable
class AppInlineMessageSpec {
  const AppInlineMessageSpec({
    required this.background,
    required this.border,
    required this.foreground,
    required this.messageStyle,
  });

  final Color background;
  final Color border;
  final Color foreground;
  final TextStyle messageStyle;
}

/// Tone-driven inline message styles, built once per theme.
@immutable
class AppInlineMessageStyles extends ThemeExtension<AppInlineMessageStyles> {
  AppInlineMessageStyles._(Map<AppInlineMessageTone, AppInlineMessageSpec> specs) : _specs = Map.unmodifiable(specs);

  factory AppInlineMessageStyles.from({required AppColors colors, required AppTypography typography}) {
    final message = typography.body;
    return AppInlineMessageStyles._({
      AppInlineMessageTone.info: AppInlineMessageSpec(
        background: colors.primaryWash,
        border: colors.primaryBorderSubtle,
        foreground: colors.primary,
        messageStyle: message.copyWith(color: colors.primary),
      ),
      AppInlineMessageTone.success: AppInlineMessageSpec(
        background: colors.successWash,
        border: colors.successBorder,
        foreground: colors.successText,
        messageStyle: message.copyWith(color: colors.successText),
      ),
      AppInlineMessageTone.warning: AppInlineMessageSpec(
        background: colors.warningContainer,
        border: colors.warning,
        foreground: colors.warningText,
        messageStyle: message.copyWith(color: colors.warningText),
      ),
      AppInlineMessageTone.danger: AppInlineMessageSpec(
        background: colors.dangerWash,
        border: colors.dangerBorder,
        foreground: colors.dangerText,
        messageStyle: message.copyWith(color: colors.dangerText),
      ),
    });
  }

  static AppInlineMessageStyles of(BuildContext context) {
    return Theme.of(context).extension<AppInlineMessageStyles>()!;
  }

  final Map<AppInlineMessageTone, AppInlineMessageSpec> _specs;

  AppInlineMessageSpec specFor(AppInlineMessageTone tone) => _specs[tone]!;

  @override
  AppInlineMessageStyles copyWith() => this;

  @override
  AppInlineMessageStyles lerp(covariant AppInlineMessageStyles? other, double t) {
    if (other == null) return this;
    return _LerpAppInlineMessageStyles(this, other, t);
  }
}

/// A lazily interpolated [AppInlineMessageStyles].
///
/// [ThemeExtension.lerp] has to return the whole extension, but a widget only reads the single tone spec it needs.
/// This subclass keeps the two endpoint styles and the interpolation factor, and lerps a tone only when [specFor] asks for it.
@immutable
class _LerpAppInlineMessageStyles extends AppInlineMessageStyles {
  _LerpAppInlineMessageStyles(this.from, this.to, this.t) : super._(const {});

  final AppInlineMessageStyles from;
  final AppInlineMessageStyles to;
  final double t;

  /// Memoized specs lerped for [t].
  final Map<AppInlineMessageTone, AppInlineMessageSpec> _resolved = {};

  @override
  AppInlineMessageSpec specFor(AppInlineMessageTone tone) =>
      _resolved[tone] ??= _lerpSpec(from.specFor(tone), to.specFor(tone), t);

  static AppInlineMessageSpec _lerpSpec(AppInlineMessageSpec a, AppInlineMessageSpec b, double t) {
    return AppInlineMessageSpec(
      background: Color.lerp(a.background, b.background, t)!,
      border: Color.lerp(a.border, b.border, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      messageStyle: TextStyle.lerp(a.messageStyle, b.messageStyle, t)!,
    );
  }
}
