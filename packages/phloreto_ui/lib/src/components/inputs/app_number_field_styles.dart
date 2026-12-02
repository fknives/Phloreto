import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppNumberFieldSpec {
  const AppNumberFieldSpec({
    required this.labelStyle,
    required this.valueStyle,
    required this.descriptionStyle,
    required this.iconColor,
  });

  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final TextStyle descriptionStyle;
  final Color iconColor;
}

/// Number field styles, built once per theme.
///
/// Covers the text and icon this component paints itself.
/// The value field and slider stay driven by [InputDecorationTheme] and [SliderThemeData].
@immutable
class AppNumberFieldStyles extends ThemeExtension<AppNumberFieldStyles> {
  const AppNumberFieldStyles._(this.spec);

  factory AppNumberFieldStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppNumberFieldStyles._(
      AppNumberFieldSpec(
        labelStyle: typography.body.copyWith(color: colors.textMuted),
        valueStyle: typography.body.copyWith(color: colors.text),
        descriptionStyle: typography.bodySm.copyWith(color: colors.textDim),
        iconColor: colors.textDim,
      ),
    );
  }

  static AppNumberFieldStyles of(BuildContext context) {
    return Theme.of(context).extension<AppNumberFieldStyles>()!;
  }

  final AppNumberFieldSpec spec;

  @override
  AppNumberFieldStyles copyWith({AppNumberFieldSpec? spec}) => spec == null ? this : AppNumberFieldStyles._(spec);

  @override
  AppNumberFieldStyles lerp(covariant AppNumberFieldStyles? other, double t) {
    if (other == null) return this;
    return AppNumberFieldStyles._(
      AppNumberFieldSpec(
        labelStyle: TextStyle.lerp(spec.labelStyle, other.spec.labelStyle, t)!,
        valueStyle: TextStyle.lerp(spec.valueStyle, other.spec.valueStyle, t)!,
        descriptionStyle: TextStyle.lerp(spec.descriptionStyle, other.spec.descriptionStyle, t)!,
        iconColor: Color.lerp(spec.iconColor, other.spec.iconColor, t)!,
      ),
    );
  }
}
