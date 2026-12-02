import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

@immutable
class AppMenuButtonSpec {
  const AppMenuButtonSpec({
    required this.menuStyle,
    required this.itemStyle,
    required this.labelStyle,
    required this.iconColor,
    required this.iconSize,
    required this.alignmentOffset,
  });

  final MenuStyle menuStyle;
  final ButtonStyle itemStyle;
  final TextStyle labelStyle;
  final Color iconColor;
  final double iconSize;
  final Offset alignmentOffset;
}

/// Menu button styles, built once per theme.
@immutable
class AppMenuButtonStyles extends ThemeExtension<AppMenuButtonStyles> {
  const AppMenuButtonStyles._(this.spec);

  factory AppMenuButtonStyles.from({required AppColors colors, required AppTypography typography}) {
    final itemShape = RoundedRectangleBorder(borderRadius: AppRadii.smAll);
    return AppMenuButtonStyles._(
      AppMenuButtonSpec(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(colors.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(AppMenuButtonMetrics.menuPadding)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: AppRadii.smAll,
              side: BorderSide(color: colors.border),
            ),
          ),
        ),
        itemStyle: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(colors.text),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) return colors.focusRingWash;
            if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
              return colors.hover;
            }
            return Colors.transparent;
          }),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: AppMenuButtonMetrics.itemPaddingX,
              vertical: AppMenuButtonMetrics.itemPaddingY,
            ),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(0, AppMenuButtonMetrics.itemMinHeight)),
          shape: WidgetStatePropertyAll(itemShape),
          textStyle: WidgetStatePropertyAll(typography.body),
        ),
        labelStyle: typography.body.copyWith(color: colors.text),
        iconColor: colors.textMuted,
        iconSize: AppMenuButtonMetrics.iconSize,
        alignmentOffset: AppMenuButtonMetrics.alignmentOffset,
      ),
    );
  }

  static AppMenuButtonStyles of(BuildContext context) {
    return Theme.of(context).extension<AppMenuButtonStyles>()!;
  }

  final AppMenuButtonSpec spec;

  @override
  AppMenuButtonStyles copyWith({AppMenuButtonSpec? spec}) => spec == null ? this : AppMenuButtonStyles._(spec);

  @override
  AppMenuButtonStyles lerp(covariant AppMenuButtonStyles? other, double t) {
    if (other == null) return this;
    return AppMenuButtonStyles._(
      AppMenuButtonSpec(
        menuStyle: MenuStyle.lerp(spec.menuStyle, other.spec.menuStyle, t)!,
        itemStyle: ButtonStyle.lerp(spec.itemStyle, other.spec.itemStyle, t)!,
        labelStyle: TextStyle.lerp(spec.labelStyle, other.spec.labelStyle, t)!,
        iconColor: Color.lerp(spec.iconColor, other.spec.iconColor, t)!,
        iconSize: lerpDouble(spec.iconSize, other.spec.iconSize, t)!,
        alignmentOffset: Offset.lerp(spec.alignmentOffset, other.spec.alignmentOffset, t)!,
      ),
    );
  }
}
