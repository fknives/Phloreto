import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import 'app_text_field_styles.dart';

enum AppTextFieldWidth { small, medium, large, expanded, custom }

/// A themed text field.
///
/// The border, radius and label colors come from the app's `InputDecorationTheme`.
/// The size selects the text, hint, padding and fill defaults from [AppTextFieldStyles], `muted` dims the value.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.size = AppTextFieldSize.form,
    this.width,
    this.customWidth,
    this.muted = false,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.onTapOutside,
    this.prefixIcon,
    this.suffixIcon,
  }) : assert(
         width != AppTextFieldWidth.custom || (customWidth != null && customWidth > 0),
         'customWidth must be positive when width is custom.',
       );

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? labelText;
  final String? hintText;
  final AppTextFieldSize size;
  final AppTextFieldWidth? width;

  /// Exact width used when [width] is [AppTextFieldWidth.custom].
  final double? customWidth;

  final bool muted;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TapRegionCallback? onTapOutside;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spec = AppTextFieldStyles.of(context).specFor(size);

    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      style: muted ? spec.mutedStyle : spec.style,
      cursorColor: colors.primary,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTapOutside: onTapOutside,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        hintStyle: spec.hintStyle,
        contentPadding: spec.contentPadding,
        isDense: spec.isDense,
        filled: spec.filled,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        floatingLabelBehavior: labelText == null ? null : FloatingLabelBehavior.always,
      ),
    );

    final effectiveWidth =
        width ?? (size == AppTextFieldSize.title ? AppTextFieldWidth.medium : AppTextFieldWidth.expanded);
    if (effectiveWidth == AppTextFieldWidth.expanded) return field;

    final double computedWidth = switch (effectiveWidth) {
      AppTextFieldWidth.custom => customWidth!,
      AppTextFieldWidth.small => _characterWidth(context, spec, AppTextFieldMetrics.smallChars),
      AppTextFieldWidth.medium => _characterWidth(context, spec, AppTextFieldMetrics.mediumChars),
      AppTextFieldWidth.large => _characterWidth(context, spec, AppTextFieldMetrics.largeChars),
      AppTextFieldWidth.expanded => 0.0,
    };

    return SizedBox(width: computedWidth, child: field);
  }

  double _characterWidth(BuildContext context, AppTextFieldSpec spec, int characters) {
    final fontSize = spec.style.fontSize ?? 14;
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(fontSize);
    return characters * scaledFontSize * AppTextFieldMetrics.characterEm +
        spec.contentPadding.horizontal +
        AppTextFieldMetrics.widthSlack;
  }
}
