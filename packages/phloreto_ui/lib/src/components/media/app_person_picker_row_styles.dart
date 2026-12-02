import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppPersonPickerRowSpec {
  const AppPersonPickerRowSpec({
    required this.selectedIconColor,
    required this.unselectedIconColor,
    required this.titleStyle,
  });

  final Color selectedIconColor;
  final Color unselectedIconColor;
  final TextStyle titleStyle;
}

/// Person picker row styles, built once per theme.
@immutable
class AppPersonPickerRowStyles extends ThemeExtension<AppPersonPickerRowStyles> {
  const AppPersonPickerRowStyles._(this.spec);

  factory AppPersonPickerRowStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppPersonPickerRowStyles._(
      AppPersonPickerRowSpec(
        selectedIconColor: colors.primary,
        unselectedIconColor: colors.textDim,
        titleStyle: typography.body.copyWith(color: colors.text, fontWeight: FontWeight.w600),
      ),
    );
  }

  static AppPersonPickerRowStyles of(BuildContext context) {
    return Theme.of(context).extension<AppPersonPickerRowStyles>()!;
  }

  final AppPersonPickerRowSpec spec;

  @override
  AppPersonPickerRowStyles copyWith({AppPersonPickerRowSpec? spec}) {
    return spec == null ? this : AppPersonPickerRowStyles._(spec);
  }

  @override
  AppPersonPickerRowStyles lerp(covariant AppPersonPickerRowStyles? other, double t) {
    if (other == null) return this;
    return AppPersonPickerRowStyles._(
      AppPersonPickerRowSpec(
        selectedIconColor: Color.lerp(spec.selectedIconColor, other.spec.selectedIconColor, t)!,
        unselectedIconColor: Color.lerp(spec.unselectedIconColor, other.spec.unselectedIconColor, t)!,
        titleStyle: TextStyle.lerp(spec.titleStyle, other.spec.titleStyle, t)!,
      ),
    );
  }
}
