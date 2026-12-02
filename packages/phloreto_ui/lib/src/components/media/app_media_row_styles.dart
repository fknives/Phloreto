import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppMediaRowTone { primary, muted }

/// Shared styles for media rows (avatars + title + trailing action).
@immutable
class AppMediaRowStyles extends ThemeExtension<AppMediaRowStyles> {
  const AppMediaRowStyles({
    required this.titleStyle,
    required this.mutedTitleStyle,
    required this.hoverColor,
    required this.focusColor,
    required this.highlightedBorder,
  });

  factory AppMediaRowStyles.from({required AppColors colors, required AppTypography typography}) {
    final base = typography.body.copyWith(fontWeight: FontWeight.w600);
    return AppMediaRowStyles(
      titleStyle: base.copyWith(color: colors.text),
      mutedTitleStyle: base.copyWith(color: colors.textMuted),
      hoverColor: colors.mediaHoverWash,
      focusColor: colors.focusRingWash,
      highlightedBorder: colors.borderStrong,
    );
  }

  static AppMediaRowStyles of(BuildContext context) {
    return Theme.of(context).extension<AppMediaRowStyles>()!;
  }

  final TextStyle titleStyle;
  final TextStyle mutedTitleStyle;
  final Color hoverColor;
  final Color focusColor;
  final Color highlightedBorder;

  TextStyle titleStyleFor(AppMediaRowTone tone) => tone == AppMediaRowTone.primary ? titleStyle : mutedTitleStyle;

  @override
  AppMediaRowStyles copyWith({
    TextStyle? titleStyle,
    TextStyle? mutedTitleStyle,
    Color? hoverColor,
    Color? focusColor,
    Color? highlightedBorder,
  }) {
    return AppMediaRowStyles(
      titleStyle: titleStyle ?? this.titleStyle,
      mutedTitleStyle: mutedTitleStyle ?? this.mutedTitleStyle,
      hoverColor: hoverColor ?? this.hoverColor,
      focusColor: focusColor ?? this.focusColor,
      highlightedBorder: highlightedBorder ?? this.highlightedBorder,
    );
  }

  @override
  AppMediaRowStyles lerp(covariant AppMediaRowStyles? other, double t) {
    if (other == null) return this;
    return AppMediaRowStyles(
      titleStyle: TextStyle.lerp(titleStyle, other.titleStyle, t)!,
      mutedTitleStyle: TextStyle.lerp(mutedTitleStyle, other.mutedTitleStyle, t)!,
      hoverColor: Color.lerp(hoverColor, other.hoverColor, t)!,
      focusColor: Color.lerp(focusColor, other.focusColor, t)!,
      highlightedBorder: Color.lerp(highlightedBorder, other.highlightedBorder, t)!,
    );
  }
}
