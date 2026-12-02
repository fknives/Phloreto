import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppChipTone { neutral, primary, danger, success }

@immutable
class AppChipSpec {
  const AppChipSpec({
    required this.background,
    required this.border,
    required this.foreground,
    required this.iconColor,
    required this.labelStyle,
  });

  final Color background;
  final Color border;
  final Color foreground;
  final Color iconColor;
  final TextStyle labelStyle;
}

/// Tone-driven chip styles, built once per theme.
@immutable
class AppChipStyles extends ThemeExtension<AppChipStyles> {
  AppChipStyles._(Map<AppChipTone, AppChipSpec> chips) : _chips = Map.unmodifiable(chips);

  factory AppChipStyles.from({required AppColors colors, required AppTypography typography}) {
    final chipLabel = typography.bodySm.copyWith(fontWeight: FontWeight.w600);
    return AppChipStyles._({
      AppChipTone.neutral: AppChipSpec(
        background: colors.surfaceRaised,
        border: colors.borderStrong,
        foreground: colors.textMuted,
        iconColor: colors.textMuted,
        labelStyle: chipLabel,
      ),
      AppChipTone.primary: AppChipSpec(
        background: colors.primaryWash,
        border: colors.primaryBorder,
        foreground: colors.primary,
        iconColor: colors.primary,
        labelStyle: chipLabel,
      ),
      AppChipTone.danger: AppChipSpec(
        background: colors.dangerWash,
        border: colors.dangerBorder,
        foreground: colors.dangerText,
        iconColor: colors.danger,
        labelStyle: chipLabel,
      ),
      AppChipTone.success: AppChipSpec(
        background: colors.successWash,
        border: colors.successBorder,
        foreground: colors.successText,
        iconColor: colors.success,
        labelStyle: chipLabel,
      ),
    });
  }

  static AppChipStyles of(BuildContext context) {
    return Theme.of(context).extension<AppChipStyles>()!;
  }

  final Map<AppChipTone, AppChipSpec> _chips;

  AppChipSpec specFor(AppChipTone tone) => _chips[tone]!;

  @override
  AppChipStyles copyWith() => this;

  @override
  AppChipStyles lerp(covariant AppChipStyles? other, double t) {
    if (other == null) return this;
    return _LerpAppChipStyles(this, other, t);
  }
}

/// A lazily interpolated [AppChipStyles].
///
/// [ThemeExtension.lerp] has to return the whole extension, but a widget only reads the single tone spec it needs.
/// This subclass keeps the two endpoint styles and the interpolation factor, and lerps a tone only when [specFor] asks for it.
@immutable
class _LerpAppChipStyles extends AppChipStyles {
  _LerpAppChipStyles(this.from, this.to, this.t) : super._(const {});

  final AppChipStyles from;
  final AppChipStyles to;
  final double t;

  /// Memoized specs lerped for [t].
  final Map<AppChipTone, AppChipSpec> _resolved = {};

  @override
  AppChipSpec specFor(AppChipTone tone) => _resolved[tone] ??= _lerpSpec(from.specFor(tone), to.specFor(tone), t);

  static AppChipSpec _lerpSpec(AppChipSpec a, AppChipSpec b, double t) {
    return AppChipSpec(
      background: Color.lerp(a.background, b.background, t)!,
      border: Color.lerp(a.border, b.border, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      iconColor: Color.lerp(a.iconColor, b.iconColor, t)!,
      labelStyle: TextStyle.lerp(a.labelStyle, b.labelStyle, t)!,
    );
  }
}
