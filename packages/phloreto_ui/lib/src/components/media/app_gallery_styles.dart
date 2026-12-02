import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppGalleryImageTone { neutral, muted, danger }

@immutable
class AppGallerySpec {
  const AppGallerySpec({
    required this.tileBackground,
    required this.border,
    required this.activeBorder,
    required this.mutedBorder,
    required this.dangerBorder,
    required this.overlayColor,
    required this.brokenIconColor,
    required this.brokenLabelStyle,
  });

  final Color tileBackground;

  /// Neutral tile border at rest.
  final Color border;

  /// Neutral tile border while hovered or focused.
  final Color activeBorder;

  final Color mutedBorder;
  final Color dangerBorder;

  /// Hover, focus and pressed overlay for the tile's `InkWell`.
  final WidgetStateProperty<Color?> overlayColor;

  final Color brokenIconColor;
  final TextStyle brokenLabelStyle;

  /// Border for [tone], raised for the neutral tile while hovered or focused.
  WidgetStateBorderSide borderFor(AppGalleryImageTone tone) {
    final (rest, active) = switch (tone) {
      AppGalleryImageTone.danger => (dangerBorder, dangerBorder),
      AppGalleryImageTone.muted => (mutedBorder, mutedBorder),
      AppGalleryImageTone.neutral => (border, activeBorder),
    };
    return WidgetStateBorderSide.resolveWith((states) {
      final interactive = states.contains(WidgetState.hovered) || states.contains(WidgetState.focused);
      return BorderSide(color: interactive ? active : rest, width: AppGalleryMetrics.tileBorderWidth);
    });
  }
}

/// Gallery styles, built once per theme.
///
/// The tile skin lives here; tile size, spacing and cache buckets stay in
/// `AppGalleryMetrics`, and page spacing comes from `AppLayout`.
@immutable
class AppGalleryStyles extends ThemeExtension<AppGalleryStyles> {
  const AppGalleryStyles._(this.spec);

  factory AppGalleryStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppGalleryStyles._(
      AppGallerySpec(
        tileBackground: colors.surfaceRaised,
        border: colors.border,
        activeBorder: colors.borderStrong,
        mutedBorder: colors.borderStrong,
        dangerBorder: colors.dangerBorder,
        overlayColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.focused)) return colors.focusRingWash;
          if (states.contains(WidgetState.hovered)) return colors.mediaHoverWash;
          if (states.contains(WidgetState.pressed)) return colors.primaryWash;
          return Colors.transparent;
        }),
        brokenIconColor: colors.textDim,
        brokenLabelStyle: typography.bodySm.copyWith(color: colors.textDim),
      ),
    );
  }

  static AppGalleryStyles of(BuildContext context) {
    return Theme.of(context).extension<AppGalleryStyles>()!;
  }

  final AppGallerySpec spec;

  @override
  AppGalleryStyles copyWith({AppGallerySpec? spec}) => spec == null ? this : AppGalleryStyles._(spec);

  @override
  AppGalleryStyles lerp(covariant AppGalleryStyles? other, double t) {
    if (other == null) return this;
    return AppGalleryStyles._(
      AppGallerySpec(
        tileBackground: Color.lerp(spec.tileBackground, other.spec.tileBackground, t)!,
        border: Color.lerp(spec.border, other.spec.border, t)!,
        activeBorder: Color.lerp(spec.activeBorder, other.spec.activeBorder, t)!,
        mutedBorder: Color.lerp(spec.mutedBorder, other.spec.mutedBorder, t)!,
        dangerBorder: Color.lerp(spec.dangerBorder, other.spec.dangerBorder, t)!,
        overlayColor: WidgetStateProperty.lerp<Color?>(spec.overlayColor, other.spec.overlayColor, t, Color.lerp)!,
        brokenIconColor: Color.lerp(spec.brokenIconColor, other.spec.brokenIconColor, t)!,
        brokenLabelStyle: TextStyle.lerp(spec.brokenLabelStyle, other.spec.brokenLabelStyle, t)!,
      ),
    );
  }
}
