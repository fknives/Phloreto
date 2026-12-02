import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppFaceBoxTone { primary, neutral }

@immutable
class AppFaceBoxSpec {
  const AppFaceBoxSpec({
    required this.border,
    required this.highlight,
    required this.labelBackground,
    required this.labelForeground,
    required this.labelStyle,
  });

  final Color border;
  final Color highlight;
  final Color labelBackground;
  final Color labelForeground;
  final TextStyle labelStyle;
}

/// Face box styles, built once per theme.
@immutable
class AppFaceBoxStyles extends ThemeExtension<AppFaceBoxStyles> {
  const AppFaceBoxStyles._({required this.primary, required this.neutral});

  factory AppFaceBoxStyles.from({required AppColors colors, required AppTypography typography}) {
    final labelStyle = typography.label.copyWith(fontVariations: const [FontVariation('wght', 650)]);
    return AppFaceBoxStyles._(
      primary: AppFaceBoxSpec(
        border: colors.primary,
        highlight: colors.primaryWash,
        labelBackground: colors.primary,
        labelForeground: colors.onPrimary,
        labelStyle: labelStyle,
      ),
      neutral: AppFaceBoxSpec(
        border: colors.textMuted,
        highlight: colors.mediaHoverWash,
        labelBackground: colors.textMuted,
        labelForeground: colors.background,
        labelStyle: labelStyle,
      ),
    );
  }

  static AppFaceBoxStyles of(BuildContext context) {
    return Theme.of(context).extension<AppFaceBoxStyles>()!;
  }

  final AppFaceBoxSpec primary;
  final AppFaceBoxSpec neutral;

  AppFaceBoxSpec specFor(AppFaceBoxTone tone) => switch (tone) {
    AppFaceBoxTone.primary => primary,
    AppFaceBoxTone.neutral => neutral,
  };

  @override
  AppFaceBoxStyles copyWith({AppFaceBoxSpec? primary, AppFaceBoxSpec? neutral}) {
    if (primary == null && neutral == null) return this;
    return AppFaceBoxStyles._(primary: primary ?? this.primary, neutral: neutral ?? this.neutral);
  }

  @override
  AppFaceBoxStyles lerp(covariant AppFaceBoxStyles? other, double t) {
    if (other == null) return this;
    return AppFaceBoxStyles._(
      primary: _lerpSpec(primary, other.primary, t),
      neutral: _lerpSpec(neutral, other.neutral, t),
    );
  }

  static AppFaceBoxSpec _lerpSpec(AppFaceBoxSpec a, AppFaceBoxSpec b, double t) {
    return AppFaceBoxSpec(
      border: Color.lerp(a.border, b.border, t)!,
      highlight: Color.lerp(a.highlight, b.highlight, t)!,
      labelBackground: Color.lerp(a.labelBackground, b.labelBackground, t)!,
      labelForeground: Color.lerp(a.labelForeground, b.labelForeground, t)!,
      labelStyle: TextStyle.lerp(a.labelStyle, b.labelStyle, t)!,
    );
  }
}
