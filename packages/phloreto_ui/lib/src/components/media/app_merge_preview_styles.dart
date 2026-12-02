import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppMergePreviewSpec {
  const AppMergePreviewSpec({
    required this.targetNameStyle,
    required this.sourceNameStyle,
    required this.arrowColor,
    required this.avatarRing,
    required this.countBackground,
    required this.countBorder,
    required this.countStyle,
  });

  final TextStyle targetNameStyle;
  final TextStyle sourceNameStyle;
  final Color arrowColor;
  final Color avatarRing;
  final Color countBackground;
  final Color countBorder;
  final TextStyle countStyle;
}

/// Merge preview styles, built once per theme.
@immutable
class AppMergePreviewStyles extends ThemeExtension<AppMergePreviewStyles> {
  const AppMergePreviewStyles._(this.spec);

  factory AppMergePreviewStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppMergePreviewStyles._(
      AppMergePreviewSpec(
        targetNameStyle: typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
        sourceNameStyle: typography.bodySm.copyWith(color: colors.textMuted),
        arrowColor: colors.textDim,
        avatarRing: colors.background,
        countBackground: colors.surfaceRaised,
        countBorder: colors.borderStrong,
        countStyle: typography.bodySm.copyWith(color: colors.text, fontWeight: FontWeight.w600),
      ),
    );
  }

  static AppMergePreviewStyles of(BuildContext context) {
    return Theme.of(context).extension<AppMergePreviewStyles>()!;
  }

  final AppMergePreviewSpec spec;

  @override
  AppMergePreviewStyles copyWith({AppMergePreviewSpec? spec}) {
    return spec == null ? this : AppMergePreviewStyles._(spec);
  }

  @override
  AppMergePreviewStyles lerp(covariant AppMergePreviewStyles? other, double t) {
    if (other == null) return this;
    return AppMergePreviewStyles._(
      AppMergePreviewSpec(
        targetNameStyle: TextStyle.lerp(spec.targetNameStyle, other.spec.targetNameStyle, t)!,
        sourceNameStyle: TextStyle.lerp(spec.sourceNameStyle, other.spec.sourceNameStyle, t)!,
        arrowColor: Color.lerp(spec.arrowColor, other.spec.arrowColor, t)!,
        avatarRing: Color.lerp(spec.avatarRing, other.spec.avatarRing, t)!,
        countBackground: Color.lerp(spec.countBackground, other.spec.countBackground, t)!,
        countBorder: Color.lerp(spec.countBorder, other.spec.countBorder, t)!,
        countStyle: TextStyle.lerp(spec.countStyle, other.spec.countStyle, t)!,
      ),
    );
  }
}
