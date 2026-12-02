import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppPersonCardSpec {
  const AppPersonCardSpec({
    required this.nameStyle,
    required this.unnamedStyle,
    required this.hoverColor,
    required this.focusColor,
    required this.pinBackground,
    required this.pinForeground,
    required this.pinBorder,
  });

  final TextStyle nameStyle;
  final TextStyle unnamedStyle;
  final Color hoverColor;
  final Color focusColor;
  final Color pinBackground;
  final Color pinForeground;
  final Color pinBorder;
}

/// Person card styles, built once per theme.
@immutable
class AppPersonCardStyles extends ThemeExtension<AppPersonCardStyles> {
  const AppPersonCardStyles._(this.spec);

  factory AppPersonCardStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppPersonCardStyles._(
      AppPersonCardSpec(
        nameStyle: typography.bodySm.copyWith(color: colors.text, fontWeight: FontWeight.w500),
        unnamedStyle: typography.bodySm.copyWith(color: colors.textMuted),
        hoverColor: colors.mediaHoverWash,
        focusColor: colors.focusRingWash,
        pinBackground: colors.primary,
        pinForeground: colors.onPrimary,
        pinBorder: colors.background,
      ),
    );
  }

  static AppPersonCardStyles of(BuildContext context) {
    return Theme.of(context).extension<AppPersonCardStyles>()!;
  }

  final AppPersonCardSpec spec;

  @override
  AppPersonCardStyles copyWith({AppPersonCardSpec? spec}) => spec == null ? this : AppPersonCardStyles._(spec);

  @override
  AppPersonCardStyles lerp(covariant AppPersonCardStyles? other, double t) {
    if (other == null) return this;
    return AppPersonCardStyles._(
      AppPersonCardSpec(
        nameStyle: TextStyle.lerp(spec.nameStyle, other.spec.nameStyle, t)!,
        unnamedStyle: TextStyle.lerp(spec.unnamedStyle, other.spec.unnamedStyle, t)!,
        hoverColor: Color.lerp(spec.hoverColor, other.spec.hoverColor, t)!,
        focusColor: Color.lerp(spec.focusColor, other.spec.focusColor, t)!,
        pinBackground: Color.lerp(spec.pinBackground, other.spec.pinBackground, t)!,
        pinForeground: Color.lerp(spec.pinForeground, other.spec.pinForeground, t)!,
        pinBorder: Color.lerp(spec.pinBorder, other.spec.pinBorder, t)!,
      ),
    );
  }
}
