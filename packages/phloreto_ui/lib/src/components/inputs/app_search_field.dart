import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import 'app_text_field.dart';

/// Search input with a leading glyph and a clear action.
///
/// The caller owns the controller and the search copy.
/// Clearing empties the controller and calls [onChanged] with an empty string.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.clearTooltip,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hintText;
  final String clearTooltip;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool enabled;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleTextChanged);
  }

  @override
  void didUpdateWidget(covariant AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChanged);
      widget.controller.addListener(_handleTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleTextChanged);
    super.dispose();
  }

  void _handleTextChanged() => setState(() {});

  void _clear() {
    widget.controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasText = widget.controller.text.isNotEmpty;

    return AppTextField(
      controller: widget.controller,
      hintText: widget.hintText,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      textInputAction: TextInputAction.search,
      onChanged: widget.onChanged,
      prefixIcon: Icon(
        AppIcons.search,
        size: AppSearchFieldMetrics.iconSize,
        color: colors.textMuted,
        applyTextScaling: true,
      ),
      suffixIcon: hasText
          ? IconButton(
              tooltip: widget.clearTooltip,
              onPressed: widget.enabled ? _clear : null,
              icon: Icon(AppIcons.close, size: AppSearchFieldMetrics.iconSize, applyTextScaling: true),
              style: IconButton.styleFrom(
                foregroundColor: colors.textMuted,
                minimumSize: const Size.square(AppSearchFieldMetrics.clearMinSize),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            )
          : null,
    );
  }
}
