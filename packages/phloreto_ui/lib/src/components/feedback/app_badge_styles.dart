import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_chip_styles.dart';

@immutable
class AppBadgeSpec {
  const AppBadgeSpec({required this.background, required this.foreground, required this.labelStyle});

  final Color background;
  final Color foreground;
  final TextStyle labelStyle;
}

/// Tone-driven badge styles, built once per theme.
@immutable
class AppBadgeStyles extends ThemeExtension<AppBadgeStyles> {
  AppBadgeStyles._(Map<AppChipTone, AppBadgeSpec> badges) : _badges = Map.unmodifiable(badges);

  factory AppBadgeStyles.from({required AppColors colors, required AppTypography typography}) {
    final label = typography.caps.copyWith(letterSpacing: 0.2);
    return AppBadgeStyles._({
      AppChipTone.neutral: AppBadgeSpec(background: colors.borderStrong, foreground: colors.text, labelStyle: label),
      AppChipTone.primary: AppBadgeSpec(background: colors.primary, foreground: colors.onPrimary, labelStyle: label),
      AppChipTone.danger: AppBadgeSpec(background: colors.danger, foreground: colors.onDanger, labelStyle: label),
      AppChipTone.success: AppBadgeSpec(background: colors.success, foreground: colors.onSuccess, labelStyle: label),
    });
  }

  static AppBadgeStyles of(BuildContext context) {
    return Theme.of(context).extension<AppBadgeStyles>()!;
  }

  final Map<AppChipTone, AppBadgeSpec> _badges;

  AppBadgeSpec specFor(AppChipTone tone) => _badges[tone]!;

  @override
  AppBadgeStyles copyWith() => this;

  @override
  AppBadgeStyles lerp(covariant AppBadgeStyles? other, double t) {
    if (other == null) return this;
    return _LerpAppBadgeStyles(this, other, t);
  }
}

/// A lazily interpolated [AppBadgeStyles].
///
/// [ThemeExtension.lerp] has to return the whole extension, but a widget only reads the single tone spec it needs.
/// This subclass keeps the two endpoint styles and the interpolation factor, and lerps a tone only when [specFor] asks for it.
@immutable
class _LerpAppBadgeStyles extends AppBadgeStyles {
  _LerpAppBadgeStyles(this.from, this.to, this.t) : super._(const {});

  final AppBadgeStyles from;
  final AppBadgeStyles to;
  final double t;

  /// Memoized specs lerped for [t].
  final Map<AppChipTone, AppBadgeSpec> _resolved = {};

  @override
  AppBadgeSpec specFor(AppChipTone tone) => _resolved[tone] ??= _lerpSpec(from.specFor(tone), to.specFor(tone), t);

  static AppBadgeSpec _lerpSpec(AppBadgeSpec a, AppBadgeSpec b, double t) {
    return AppBadgeSpec(
      background: Color.lerp(a.background, b.background, t)!,
      foreground: Color.lerp(a.foreground, b.foreground, t)!,
      labelStyle: TextStyle.lerp(a.labelStyle, b.labelStyle, t)!,
    );
  }
}
