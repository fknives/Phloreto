import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppAvatarSpec {
  const AppAvatarSpec({required this.background, required this.border, required this.placeholderStyle});

  final Color background;
  final Color border;
  final TextStyle placeholderStyle;
}

/// Avatar styles, built once per theme.
@immutable
class AppAvatarStyles extends ThemeExtension<AppAvatarStyles> {
  const AppAvatarStyles._(this.spec);

  factory AppAvatarStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppAvatarStyles._(
      AppAvatarSpec(
        background: colors.surfaceRaised,
        border: colors.border,
        placeholderStyle: typography.label.copyWith(color: colors.textMuted),
      ),
    );
  }

  static AppAvatarStyles of(BuildContext context) {
    return Theme.of(context).extension<AppAvatarStyles>()!;
  }

  final AppAvatarSpec spec;

  @override
  AppAvatarStyles copyWith({AppAvatarSpec? spec}) => spec == null ? this : AppAvatarStyles._(spec);

  @override
  AppAvatarStyles lerp(covariant AppAvatarStyles? other, double t) {
    if (other == null) return this;
    return AppAvatarStyles._(
      AppAvatarSpec(
        background: Color.lerp(spec.background, other.spec.background, t)!,
        border: Color.lerp(spec.border, other.spec.border, t)!,
        placeholderStyle: TextStyle.lerp(spec.placeholderStyle, other.spec.placeholderStyle, t)!,
      ),
    );
  }
}
