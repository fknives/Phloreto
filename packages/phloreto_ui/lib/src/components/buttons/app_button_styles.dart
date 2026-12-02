import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppButtonVariant { primary, secondary, ghost, danger, dangerFilled }

enum AppButtonSize { sm, md, lg, titleBar }

enum AppButtonKind { filled, outlined, text }

@immutable
class AppButtonSpec {
  const AppButtonSpec({required this.kind, required this.style, required this.iconSize});

  final AppButtonKind kind;
  final ButtonStyle style;
  final double iconSize;
}

typedef _ButtonSpecsByVariants = Map<(AppButtonVariant, AppButtonSize), AppButtonSpec>;

/// The single source of truth for [AppButton] appearance.
@immutable
class AppButtonStyles extends ThemeExtension<AppButtonStyles> {
  AppButtonStyles._(_ButtonSpecsByVariants specs) : _specs = Map.unmodifiable(specs);

  factory AppButtonStyles.from({required AppColors colors, required AppTypography typography}) {
    final specs = <(AppButtonVariant, AppButtonSize), AppButtonSpec>{};
    for (final variant in AppButtonVariant.values) {
      for (final size in AppButtonSize.values) {
        specs[(variant, size)] = _specFor(colors: colors, typography: typography, variant: variant, size: size);
      }
    }
    return AppButtonStyles._(specs);
  }

  static AppButtonStyles of(BuildContext context) {
    return Theme.of(context).extension<AppButtonStyles>()!;
  }

  final _ButtonSpecsByVariants _specs;

  AppButtonSpec specFor(AppButtonVariant variant, AppButtonSize size) => _specs[(variant, size)]!;

  static AppButtonSpec _specFor({
    required AppColors colors,
    required AppTypography typography,
    required AppButtonVariant variant,
    required AppButtonSize size,
  }) {
    final kind = switch (variant) {
      AppButtonVariant.primary || AppButtonVariant.dangerFilled => AppButtonKind.filled,
      AppButtonVariant.secondary || AppButtonVariant.danger => AppButtonKind.outlined,
      AppButtonVariant.ghost => AppButtonKind.text,
    };
    return AppButtonSpec(
      kind: kind,
      style: _styleFor(colors: colors, typography: typography, variant: variant, size: size),
      iconSize: switch (size) {
        AppButtonSize.sm => AppButtonMetrics.iconSizeSm,
        AppButtonSize.md => AppButtonMetrics.iconSizeMd,
        AppButtonSize.lg => AppButtonMetrics.iconSizeLg,
        AppButtonSize.titleBar => AppButtonMetrics.iconSizeMd,
      },
    );
  }

  static ButtonStyle _styleFor({
    required AppColors colors,
    required AppTypography typography,
    required AppButtonVariant variant,
    required AppButtonSize size,
  }) {
    final padding = EdgeInsets.symmetric(
      horizontal: switch (size) {
        AppButtonSize.sm => AppButtonMetrics.smallPaddingX,
        AppButtonSize.md => AppButtonMetrics.paddingX,
        AppButtonSize.lg => AppButtonMetrics.largePaddingX,
        AppButtonSize.titleBar => AppButtonMetrics.paddingX,
      },
    );
    final minimumSize = Size(0, switch (size) {
      AppButtonSize.sm => AppSizes.controlSm,
      AppButtonSize.md => AppSizes.controlMd,
      AppButtonSize.lg => AppSizes.controlLg,
      AppButtonSize.titleBar => AppSizes.controlTitleBar,
    });
    final textStyle = switch (size) {
      AppButtonSize.sm => typography.bodySm.copyWith(fontWeight: FontWeight.w600),
      AppButtonSize.md => typography.label,
      AppButtonSize.lg => typography.bodyLg.copyWith(fontWeight: FontWeight.w600),
      AppButtonSize.titleBar => typography.bodySm.copyWith(fontWeight: FontWeight.w600),
    };

    final (background, disabledBackground, hover, foreground, disabledForeground, side) = switch (variant) {
      AppButtonVariant.primary => (
        colors.primary,
        colors.primaryDisabled,
        colors.primaryHover,
        colors.onPrimary,
        colors.onPrimaryDisabled,
        null,
      ),
      AppButtonVariant.secondary => (
        Colors.transparent,
        Colors.transparent,
        colors.hover,
        colors.text,
        colors.textDisabled,
        BorderSide(color: colors.borderStrong),
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        Colors.transparent,
        colors.hover,
        colors.textMuted,
        colors.textMutedDisabled,
        null,
      ),
      AppButtonVariant.danger => (
        colors.dangerWash,
        colors.dangerWashDisabled,
        colors.dangerWashHover,
        colors.dangerText,
        colors.dangerTextDisabled,
        BorderSide(color: colors.dangerBorder),
      ),
      AppButtonVariant.dangerFilled => (
        colors.danger,
        colors.dangerDisabled,
        colors.dangerHover,
        colors.onDanger,
        colors.onDangerDisabled,
        null,
      ),
    };

    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return disabledBackground;
        if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) return hover;
        return background;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return disabledForeground;
        return foreground;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return colors.focusRingWash;
        return Colors.transparent;
      }),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: WidgetStatePropertyAll(padding),
      minimumSize: WidgetStatePropertyAll(minimumSize),
      tapTargetSize: size == AppButtonSize.titleBar ? MaterialTapTargetSize.shrinkWrap : null,
      shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AppRadii.smAll)),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: colors.focusRing, width: AppButtonMetrics.focusRingWidth);
        }
        return side;
      }),
      textStyle: WidgetStatePropertyAll(textStyle),
    );
  }

  @override
  AppButtonStyles copyWith() => this;

  @override
  AppButtonStyles lerp(covariant AppButtonStyles? other, double t) {
    if (other == null) return this;
    return _LerpAppButtonStyles(this, other, t);
  }
}

/// A lazily interpolated [AppButtonStyles].
///
/// [ThemeExtension.lerp] has to return the whole extension, but we might only reads the single spec from that.
/// This subclass keeps the two endpoint styles and the interpolation factor, and lerps a spec only when [specFor] asks for it.
///
/// Resolved specs are memoized for this instance:
/// a lerped style is created once per theme-transition frame,
/// so the cache is naturally scoped to that frame and bounded by the number of variant/size combinations.
@immutable
class _LerpAppButtonStyles extends AppButtonStyles {
  _LerpAppButtonStyles(this.from, this.to, this.t) : super._(const {});

  final AppButtonStyles from;
  final AppButtonStyles to;
  final double t;

  /// Memoized specs lerped for [t].
  final Map<(AppButtonVariant, AppButtonSize), AppButtonSpec> _resolved = {};

  @override
  AppButtonSpec specFor(AppButtonVariant variant, AppButtonSize size) {
    final key = (variant, size);
    return _resolved[key] ??= _lerpSpec(from.specFor(variant, size), to.specFor(variant, size), t);
  }

  static AppButtonSpec _lerpSpec(AppButtonSpec a, AppButtonSpec b, double t) {
    return AppButtonSpec(
      kind: t < 0.5 ? a.kind : b.kind,
      style: ButtonStyle.lerp(a.style, b.style, t)!,
      iconSize: lerpDouble(a.iconSize, b.iconSize, t)!,
    );
  }
}
