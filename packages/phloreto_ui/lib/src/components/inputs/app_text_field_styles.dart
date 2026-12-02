import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

enum AppTextFieldSize { title, form }

@immutable
class AppTextFieldSpec {
  const AppTextFieldSpec({
    required this.style,
    required this.mutedStyle,
    required this.hintStyle,
    required this.contentPadding,
    required this.isDense,
    required this.filled,
  });

  /// Value style when the field is at full strength.
  final TextStyle style;

  /// Value style used when the field's [AppTextField.muted] flag is set.
  final TextStyle mutedStyle;

  final TextStyle hintStyle;
  final EdgeInsetsGeometry contentPadding;
  final bool isDense;
  final bool filled;
}

/// Text field styles, built once per theme.
///
/// Only text, padding, density and fill vary by size.
/// Border, radius, label colors and caret stay driven by [InputDecorationTheme] and [AppColors].
@immutable
class AppTextFieldStyles extends ThemeExtension<AppTextFieldStyles> {
  AppTextFieldStyles._(Map<AppTextFieldSize, AppTextFieldSpec> specs) : _specs = Map.unmodifiable(specs);

  factory AppTextFieldStyles.from({required AppColors colors, required AppTypography typography}) {
    return AppTextFieldStyles._({
      AppTextFieldSize.title: AppTextFieldSpec(
        style: typography.h3.copyWith(color: colors.text),
        mutedStyle: typography.h3.copyWith(color: colors.textMuted),
        hintStyle: typography.h3.copyWith(color: colors.textMuted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTextFieldMetrics.titlePaddingX,
          vertical: AppTextFieldMetrics.titlePaddingY,
        ),
        isDense: true,
        filled: false,
      ),
      AppTextFieldSize.form: AppTextFieldSpec(
        style: typography.body.copyWith(color: colors.text),
        mutedStyle: typography.body.copyWith(color: colors.textMuted),
        hintStyle: typography.body.copyWith(color: colors.textDim),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppInputMetrics.paddingX,
          vertical: AppInputMetrics.paddingY,
        ),
        isDense: false,
        filled: true,
      ),
    });
  }

  static AppTextFieldStyles of(BuildContext context) {
    return Theme.of(context).extension<AppTextFieldStyles>()!;
  }

  final Map<AppTextFieldSize, AppTextFieldSpec> _specs;

  AppTextFieldSpec specFor(AppTextFieldSize size) => _specs[size]!;

  @override
  AppTextFieldStyles copyWith() => this;

  @override
  AppTextFieldStyles lerp(covariant AppTextFieldStyles? other, double t) {
    if (other == null) return this;
    return _LerpAppTextFieldStyles(this, other, t);
  }
}

/// A lazily interpolated [AppTextFieldStyles].
///
/// [ThemeExtension.lerp] has to return the whole extension, but a widget only reads the single size spec it needs.
/// This subclass keeps the two endpoint styles and the interpolation factor, and lerps a size only when [specFor] asks for it.
@immutable
class _LerpAppTextFieldStyles extends AppTextFieldStyles {
  _LerpAppTextFieldStyles(this.from, this.to, this.t) : super._(const {});

  final AppTextFieldStyles from;
  final AppTextFieldStyles to;
  final double t;

  /// Memoized specs lerped for [t].
  final Map<AppTextFieldSize, AppTextFieldSpec> _resolved = {};

  @override
  AppTextFieldSpec specFor(AppTextFieldSize size) =>
      _resolved[size] ??= _lerpSpec(from.specFor(size), to.specFor(size), t);

  static AppTextFieldSpec _lerpSpec(AppTextFieldSpec a, AppTextFieldSpec b, double t) {
    return AppTextFieldSpec(
      style: TextStyle.lerp(a.style, b.style, t)!,
      mutedStyle: TextStyle.lerp(a.mutedStyle, b.mutedStyle, t)!,
      hintStyle: TextStyle.lerp(a.hintStyle, b.hintStyle, t)!,
      contentPadding: EdgeInsetsGeometry.lerp(a.contentPadding, b.contentPadding, t)!,
      isDense: t < 0.5 ? a.isDense : b.isDense,
      filled: t < 0.5 ? a.filled : b.filled,
    );
  }
}
