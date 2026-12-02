import 'package:flutter/material.dart';

/// Typography tokens for app code.
///
/// [AppTypography] is the authoring API for our own screens and components.
/// Read it through `context.typography`:
///
/// ```dart
/// Text('Photos', style: context.typography.h2.copyWith(color: context.colors.text));
/// ```
///
/// Material widgets keep using [ThemeData.textTheme].
/// AppTheme maps this type scale into [ThemeData.textTheme] and `primaryTextTheme`,
/// so framework widgets (dialogs, tooltips, snack bars, menus, inputs) stay consistent without app code touching those roles.
///
/// All text uses the bundled Inter variable font.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.h1,
    required this.h2,
    required this.h3,
    required this.bodyLg,
    required this.body,
    required this.bodySm,
    required this.label,
    required this.caps,
    required this.stat,
  });

  final TextStyle display;
  final TextStyle h1;
  final TextStyle h2;
  final TextStyle h3;
  final TextStyle bodyLg;
  final TextStyle body;
  final TextStyle bodySm;
  final TextStyle label;
  final TextStyle caps;
  final TextStyle stat;

  static const standard = AppTypography(
    display: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 36,
      height: 1.22,
      fontWeight: FontWeight.w700,
      fontVariations: [FontVariation('wght', 700)],
      letterSpacing: -0.72,
    ),
    h1: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 28,
      height: 1.29,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 650)],
      letterSpacing: -0.56,
    ),
    h2: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 22,
      height: 1.36,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 650)],
      letterSpacing: -0.22,
    ),
    h3: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 18,
      height: 1.44,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 600)],
      letterSpacing: -0.18,
    ),
    bodyLg: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 15,
      height: 1.53,
      fontWeight: FontWeight.w400,
      fontVariations: [FontVariation('wght', 400)],
    ),
    body: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 13.5,
      height: 1.56,
      fontWeight: FontWeight.w400,
      fontVariations: [FontVariation('wght', 400)],
    ),
    bodySm: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 12.5,
      height: 1.44,
      fontWeight: FontWeight.w400,
      fontVariations: [FontVariation('wght', 400)],
    ),
    label: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 12,
      height: 1.33,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 600)],
    ),
    caps: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 11,
      height: 1.45,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 650)],
      letterSpacing: 1.43,
    ),
    stat: TextStyle(
      fontFamily: 'packages/phloreto_ui/Inter',
      fontSize: 21,
      height: 1.33,
      fontWeight: FontWeight.w600,
      fontVariations: [FontVariation('wght', 650)],
      fontFeatures: [FontFeature.tabularFigures()],
      letterSpacing: -0.21,
    ),
  );

  TextTheme toTextTheme() {
    return TextTheme(
      displayLarge: display,
      displayMedium: display,
      displaySmall: h1,
      headlineLarge: h1,
      headlineMedium: h2,
      headlineSmall: h3,
      titleLarge: h3,
      titleMedium: bodyLg.copyWith(fontWeight: FontWeight.w600, fontVariations: const [FontVariation('wght', 600)]),
      titleSmall: label,
      bodyLarge: bodyLg,
      bodyMedium: body,
      bodySmall: bodySm,
      labelLarge: label,
      labelMedium: label,
      labelSmall: caps,
    );
  }

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? h1,
    TextStyle? h2,
    TextStyle? h3,
    TextStyle? bodyLg,
    TextStyle? body,
    TextStyle? bodySm,
    TextStyle? label,
    TextStyle? caps,
    TextStyle? stat,
  }) {
    return AppTypography(
      display: display ?? this.display,
      h1: h1 ?? this.h1,
      h2: h2 ?? this.h2,
      h3: h3 ?? this.h3,
      bodyLg: bodyLg ?? this.bodyLg,
      body: body ?? this.body,
      bodySm: bodySm ?? this.bodySm,
      label: label ?? this.label,
      caps: caps ?? this.caps,
      stat: stat ?? this.stat,
    );
  }

  @override
  AppTypography lerp(covariant AppTypography? other, double t) {
    if (other == null) return this;
    return AppTypography(
      display: TextStyle.lerp(display, other.display, t)!,
      h1: TextStyle.lerp(h1, other.h1, t)!,
      h2: TextStyle.lerp(h2, other.h2, t)!,
      h3: TextStyle.lerp(h3, other.h3, t)!,
      bodyLg: TextStyle.lerp(bodyLg, other.bodyLg, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      bodySm: TextStyle.lerp(bodySm, other.bodySm, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      caps: TextStyle.lerp(caps, other.caps, t)!,
      stat: TextStyle.lerp(stat, other.stat, t)!,
    );
  }
}
