import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppStatCardSpec {
  const AppStatCardSpec({
    required this.background,
    required this.border,
    required this.labelStyle,
    required this.valueStyle,
    required this.descriptionStyle,
    required this.iconColor,
  });

  final Color background;
  final Color border;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final TextStyle descriptionStyle;
  final Color iconColor;
}

/// Stat card styles, built once per theme.
@immutable
class AppStatCardStyles extends ThemeExtension<AppStatCardStyles> {
  const AppStatCardStyles._(this.spec);

  factory AppStatCardStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppStatCardStyles._(
      AppStatCardSpec(
        background: colors.surface,
        border: colors.border,
        labelStyle: typography.bodySm.copyWith(color: colors.textMuted),
        valueStyle: typography.stat.copyWith(color: colors.text),
        descriptionStyle: typography.bodySm.copyWith(color: colors.textDim),
        iconColor: colors.textDim,
      ),
    );
  }

  static AppStatCardStyles of(BuildContext context) {
    return Theme.of(context).extension<AppStatCardStyles>()!;
  }

  final AppStatCardSpec spec;

  @override
  AppStatCardStyles copyWith({AppStatCardSpec? spec}) => spec == null ? this : AppStatCardStyles._(spec);

  @override
  AppStatCardStyles lerp(covariant AppStatCardStyles? other, double t) {
    if (other == null) return this;
    return AppStatCardStyles._(
      AppStatCardSpec(
        background: Color.lerp(spec.background, other.spec.background, t)!,
        border: Color.lerp(spec.border, other.spec.border, t)!,
        labelStyle: TextStyle.lerp(spec.labelStyle, other.spec.labelStyle, t)!,
        valueStyle: TextStyle.lerp(spec.valueStyle, other.spec.valueStyle, t)!,
        descriptionStyle: TextStyle.lerp(spec.descriptionStyle, other.spec.descriptionStyle, t)!,
        iconColor: Color.lerp(spec.iconColor, other.spec.iconColor, t)!,
      ),
    );
  }
}
