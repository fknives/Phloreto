import 'package:flutter/material.dart';

/// Semantic color tokens shared.
///
/// Widgets must read these through `context.colors`.
/// They must not branch on `Theme.of(context).brightness` or contain brand hex values.
/// Alpha-derived roles (washes, borders, containers, disabled tones) live here too,
/// so components do not call `.withValues` themselves.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSubtle,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.textDim,
    required this.textDisabled,
    required this.textMutedDisabled,
    required this.textDimDisabled,
    required this.primary,
    required this.onPrimary,
    required this.onPrimaryDisabled,
    required this.primaryHover,
    required this.primaryWash,
    required this.primaryBorder,
    required this.primaryBorderSubtle,
    required this.primaryDisabled,
    required this.success,
    required this.onSuccess,
    required this.successText,
    required this.successWash,
    required this.successBorder,
    required this.successContainer,
    required this.warning,
    required this.onWarning,
    required this.warningText,
    required this.warningContainer,
    required this.danger,
    required this.dangerWash,
    required this.dangerWashHover,
    required this.dangerWashDisabled,
    required this.dangerBorder,
    required this.dangerBorderSubtle,
    required this.dangerContainer,
    required this.dangerDisabled,
    required this.dangerHover,
    required this.onDanger,
    required this.onDangerDisabled,
    required this.dangerText,
    required this.dangerTextDisabled,
    required this.focusRing,
    required this.focusRingWash,
    required this.hover,
    required this.mediaHoverWash,
    required this.pressed,
    required this.skeleton,
    required this.scrim,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;

  /// Subtle chrome surface, one step between [background] and [surface].
  final Color surfaceSubtle;

  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textMuted;
  final Color textDim;
  final Color textDisabled;
  final Color textMutedDisabled;
  final Color textDimDisabled;
  final Color primary;
  final Color onPrimary;
  final Color onPrimaryDisabled;
  final Color primaryHover;
  final Color primaryWash;
  final Color primaryBorder;
  final Color primaryBorderSubtle;
  final Color primaryDisabled;
  final Color success;
  final Color onSuccess;
  final Color successText;
  final Color successWash;
  final Color successBorder;
  final Color successContainer;
  final Color warning;
  final Color onWarning;
  final Color warningText;
  final Color warningContainer;
  final Color danger;
  final Color dangerWash;
  final Color dangerWashHover;
  final Color dangerWashDisabled;
  final Color dangerBorder;
  final Color dangerBorderSubtle;
  final Color dangerContainer;
  final Color dangerDisabled;

  /// Filled danger hover: a darkened danger fill, not a new brand color.
  final Color dangerHover;

  final Color onDanger;
  final Color onDangerDisabled;
  final Color dangerText;
  final Color dangerTextDisabled;
  final Color focusRing;
  final Color focusRingWash;
  final Color hover;

  /// Translucent hover wash used over media such as photos.
  final Color mediaHoverWash;

  final Color pressed;
  final Color skeleton;
  final Color scrim;
  final Color shadow;

  static const dark = AppColors(
    background: Color(0xFF0B0F14),
    surface: Color(0xFF11161D),
    surfaceRaised: Color(0xFF151C25),
    surfaceSubtle: Color(0xFF0D1218),
    border: Color(0xFF1F2933),
    borderStrong: Color(0xFF2A3642),
    text: Color(0xFFE7EEF6),
    textMuted: Color(0xFF8B98A5),
    textDim: Color(0xFF5F6F7D),
    textDisabled: Color.fromRGBO(231, 238, 246, 0.5),
    textMutedDisabled: Color.fromRGBO(139, 152, 165, 0.5),
    textDimDisabled: Color.fromRGBO(95, 111, 125, 0.5),
    primary: Color(0xFFE8607A),
    onPrimary: Color(0xFF1A0A0E),
    onPrimaryDisabled: Color.fromRGBO(26, 10, 14, 0.5),
    primaryHover: Color(0xFFF0758C),
    primaryWash: Color(0x1FE8607A),
    primaryBorder: Color.fromRGBO(232, 96, 122, 0.35),
    primaryBorderSubtle: Color.fromRGBO(232, 96, 122, 0.30),
    primaryDisabled: Color.fromRGBO(232, 96, 122, 0.45),
    success: Color(0xFF3E8E41),
    onSuccess: Color(0xFF07130A),
    successText: Color(0xFF63C97E),
    successWash: Color.fromRGBO(62, 142, 65, 0.10),
    successBorder: Color.fromRGBO(62, 142, 65, 0.35),
    successContainer: Color.fromRGBO(62, 142, 65, 0.14),
    warning: Color(0xFFF7C948),
    onWarning: Color(0xFF1A1405),
    warningText: Color(0xFFE8C98A),
    warningContainer: Color.fromRGBO(247, 201, 72, 0.16),
    danger: Color(0xFFC2410C),
    dangerWash: Color.fromRGBO(194, 65, 12, 0.10),
    dangerWashHover: Color.fromRGBO(194, 65, 12, 0.16),
    dangerWashDisabled: Color.fromRGBO(194, 65, 12, 0.045),
    dangerBorder: Color.fromRGBO(194, 65, 12, 0.45),
    dangerBorderSubtle: Color.fromRGBO(194, 65, 12, 0.35),
    dangerContainer: Color.fromRGBO(194, 65, 12, 0.12),
    dangerDisabled: Color.fromRGBO(194, 65, 12, 0.45),
    dangerHover: Color(0xFFAB390B),
    onDanger: Color(0xFFFFFFFF),
    onDangerDisabled: Color.fromRGBO(255, 255, 255, 0.5),
    dangerText: Color(0xFFFF9A6B),
    dangerTextDisabled: Color.fromRGBO(255, 154, 107, 0.5),
    focusRing: Color(0xFFF4A6B7),
    focusRingWash: Color.fromRGBO(244, 166, 183, 0.18),
    hover: Color(0xFF16202B),
    mediaHoverWash: Color.fromRGBO(231, 238, 246, 0.08),
    pressed: Color(0xFF1A2530),
    skeleton: Color(0xFF1A232C),
    scrim: Color(0x66000000),
    shadow: Color(0x66000000),
  );

  static const light = AppColors(
    background: Color(0xFFFAF7F5),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF4EFEC),
    surfaceSubtle: Color(0xFFFCFAF9),
    border: Color(0xFFE8DFDA),
    borderStrong: Color(0xFFD6C9C3),
    text: Color(0xFF1B1517),
    textMuted: Color(0xFF6B5F63),
    textDim: Color(0xFF7A6D71),
    textDisabled: Color.fromRGBO(27, 21, 23, 0.5),
    textMutedDisabled: Color.fromRGBO(107, 95, 99, 0.5),
    textDimDisabled: Color.fromRGBO(122, 109, 113, 0.5),
    primary: Color(0xFFB93B54),
    onPrimary: Color(0xFFFFFFFF),
    onPrimaryDisabled: Color.fromRGBO(255, 255, 255, 0.5),
    primaryHover: Color(0xFFA6324A),
    primaryWash: Color(0x1AB93B54),
    primaryBorder: Color.fromRGBO(185, 59, 84, 0.35),
    primaryBorderSubtle: Color.fromRGBO(185, 59, 84, 0.30),
    primaryDisabled: Color.fromRGBO(185, 59, 84, 0.45),
    success: Color(0xFF3E8E41),
    onSuccess: Color(0xFF07130A),
    successText: Color(0xFF2F7034),
    successWash: Color.fromRGBO(62, 142, 65, 0.10),
    successBorder: Color.fromRGBO(62, 142, 65, 0.35),
    successContainer: Color.fromRGBO(62, 142, 65, 0.14),
    warning: Color(0xFFF7C948),
    onWarning: Color(0xFF1A1405),
    warningText: Color(0xFF8A6508),
    warningContainer: Color.fromRGBO(247, 201, 72, 0.16),
    danger: Color(0xFFC2410C),
    dangerWash: Color.fromRGBO(194, 65, 12, 0.10),
    dangerWashHover: Color.fromRGBO(194, 65, 12, 0.16),
    dangerWashDisabled: Color.fromRGBO(194, 65, 12, 0.045),
    dangerBorder: Color.fromRGBO(194, 65, 12, 0.45),
    dangerBorderSubtle: Color.fromRGBO(194, 65, 12, 0.35),
    dangerContainer: Color.fromRGBO(194, 65, 12, 0.12),
    dangerDisabled: Color.fromRGBO(194, 65, 12, 0.45),
    dangerHover: Color(0xFFAB390B),
    onDanger: Color(0xFFFFFFFF),
    onDangerDisabled: Color.fromRGBO(255, 255, 255, 0.5),
    dangerText: Color(0xFF9A3412),
    dangerTextDisabled: Color.fromRGBO(154, 52, 18, 0.5),
    focusRing: Color(0xFFB93B54),
    focusRingWash: Color.fromRGBO(185, 59, 84, 0.18),
    hover: Color(0xFFF4EFEC),
    mediaHoverWash: Color.fromRGBO(27, 21, 23, 0.06),
    pressed: Color(0xFFEDE5E0),
    skeleton: Color(0xFFEFE8E4),
    scrim: Color(0x66000000),
    shadow: Color(0x33000000),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSubtle,
    Color? border,
    Color? borderStrong,
    Color? text,
    Color? textMuted,
    Color? textDim,
    Color? textDisabled,
    Color? textMutedDisabled,
    Color? textDimDisabled,
    Color? primary,
    Color? onPrimary,
    Color? onPrimaryDisabled,
    Color? primaryHover,
    Color? primaryWash,
    Color? primaryBorder,
    Color? primaryBorderSubtle,
    Color? primaryDisabled,
    Color? success,
    Color? onSuccess,
    Color? successText,
    Color? successWash,
    Color? successBorder,
    Color? successContainer,
    Color? warning,
    Color? onWarning,
    Color? warningText,
    Color? warningContainer,
    Color? danger,
    Color? dangerWash,
    Color? dangerWashHover,
    Color? dangerWashDisabled,
    Color? dangerBorder,
    Color? dangerBorderSubtle,
    Color? dangerContainer,
    Color? dangerDisabled,
    Color? dangerHover,
    Color? onDanger,
    Color? onDangerDisabled,
    Color? dangerText,
    Color? dangerTextDisabled,
    Color? focusRing,
    Color? focusRingWash,
    Color? hover,
    Color? mediaHoverWash,
    Color? pressed,
    Color? skeleton,
    Color? scrim,
    Color? shadow,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      text: text ?? this.text,
      textMuted: textMuted ?? this.textMuted,
      textDim: textDim ?? this.textDim,
      textDisabled: textDisabled ?? this.textDisabled,
      textMutedDisabled: textMutedDisabled ?? this.textMutedDisabled,
      textDimDisabled: textDimDisabled ?? this.textDimDisabled,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      onPrimaryDisabled: onPrimaryDisabled ?? this.onPrimaryDisabled,
      primaryHover: primaryHover ?? this.primaryHover,
      primaryWash: primaryWash ?? this.primaryWash,
      primaryBorder: primaryBorder ?? this.primaryBorder,
      primaryBorderSubtle: primaryBorderSubtle ?? this.primaryBorderSubtle,
      primaryDisabled: primaryDisabled ?? this.primaryDisabled,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successText: successText ?? this.successText,
      successWash: successWash ?? this.successWash,
      successBorder: successBorder ?? this.successBorder,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningText: warningText ?? this.warningText,
      warningContainer: warningContainer ?? this.warningContainer,
      danger: danger ?? this.danger,
      dangerWash: dangerWash ?? this.dangerWash,
      dangerWashHover: dangerWashHover ?? this.dangerWashHover,
      dangerWashDisabled: dangerWashDisabled ?? this.dangerWashDisabled,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      dangerBorderSubtle: dangerBorderSubtle ?? this.dangerBorderSubtle,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      dangerDisabled: dangerDisabled ?? this.dangerDisabled,
      dangerHover: dangerHover ?? this.dangerHover,
      onDanger: onDanger ?? this.onDanger,
      onDangerDisabled: onDangerDisabled ?? this.onDangerDisabled,
      dangerText: dangerText ?? this.dangerText,
      dangerTextDisabled: dangerTextDisabled ?? this.dangerTextDisabled,
      focusRing: focusRing ?? this.focusRing,
      focusRingWash: focusRingWash ?? this.focusRingWash,
      hover: hover ?? this.hover,
      mediaHoverWash: mediaHoverWash ?? this.mediaHoverWash,
      pressed: pressed ?? this.pressed,
      skeleton: skeleton ?? this.skeleton,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      surfaceSubtle: mix(surfaceSubtle, other.surfaceSubtle),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      text: mix(text, other.text),
      textMuted: mix(textMuted, other.textMuted),
      textDim: mix(textDim, other.textDim),
      textDisabled: mix(textDisabled, other.textDisabled),
      textMutedDisabled: mix(textMutedDisabled, other.textMutedDisabled),
      textDimDisabled: mix(textDimDisabled, other.textDimDisabled),
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      onPrimaryDisabled: mix(onPrimaryDisabled, other.onPrimaryDisabled),
      primaryHover: mix(primaryHover, other.primaryHover),
      primaryWash: mix(primaryWash, other.primaryWash),
      primaryBorder: mix(primaryBorder, other.primaryBorder),
      primaryBorderSubtle: mix(primaryBorderSubtle, other.primaryBorderSubtle),
      primaryDisabled: mix(primaryDisabled, other.primaryDisabled),
      success: mix(success, other.success),
      onSuccess: mix(onSuccess, other.onSuccess),
      successText: mix(successText, other.successText),
      successWash: mix(successWash, other.successWash),
      successBorder: mix(successBorder, other.successBorder),
      successContainer: mix(successContainer, other.successContainer),
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      warningText: mix(warningText, other.warningText),
      warningContainer: mix(warningContainer, other.warningContainer),
      danger: mix(danger, other.danger),
      dangerWash: mix(dangerWash, other.dangerWash),
      dangerWashHover: mix(dangerWashHover, other.dangerWashHover),
      dangerWashDisabled: mix(dangerWashDisabled, other.dangerWashDisabled),
      dangerBorder: mix(dangerBorder, other.dangerBorder),
      dangerBorderSubtle: mix(dangerBorderSubtle, other.dangerBorderSubtle),
      dangerContainer: mix(dangerContainer, other.dangerContainer),
      dangerDisabled: mix(dangerDisabled, other.dangerDisabled),
      dangerHover: mix(dangerHover, other.dangerHover),
      onDanger: mix(onDanger, other.onDanger),
      onDangerDisabled: mix(onDangerDisabled, other.onDangerDisabled),
      dangerText: mix(dangerText, other.dangerText),
      dangerTextDisabled: mix(dangerTextDisabled, other.dangerTextDisabled),
      focusRing: mix(focusRing, other.focusRing),
      focusRingWash: mix(focusRingWash, other.focusRingWash),
      hover: mix(hover, other.hover),
      mediaHoverWash: mix(mediaHoverWash, other.mediaHoverWash),
      pressed: mix(pressed, other.pressed),
      skeleton: mix(skeleton, other.skeleton),
      scrim: mix(scrim, other.scrim),
      shadow: mix(shadow, other.shadow),
    );
  }
}
