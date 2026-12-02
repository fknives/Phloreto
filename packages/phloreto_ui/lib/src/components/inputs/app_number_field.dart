import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../tokens/tokens.dart';
import '../feedback/app_tooltip.dart';
import 'app_number_field_layout.dart';
import 'app_number_field_styles.dart';

/// A labeled numeric setting with a slider, an editable value field and help.
///
/// The slider is limited to [min]–[max].
/// Typed values clamp to [max] by default. Pass a larger [textMax] to let settings exceed the slider's range.
class AppNumberField extends StatefulWidget {
  const AppNumberField({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.description,
    this.tooltip,
    this.decimals = 0,
    double? textMax,
    this.enabled = true,
    this.compact,
  }) : assert(max >= min, 'max must be at least min'),
       assert(textMax == null || textMax >= max, 'textMax must be null or at least max'),
       textMax = textMax ?? max;

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String? description;
  final String? tooltip;

  /// Fraction digits shown in the text field: 0 for integers, 2 for decimals.
  final int decimals;

  /// Optional upper bound for typed values. Pass a larger value (including [double.infinity]) to allow entry above the slider.
  /// Must be at least [max].
  final double textMax;

  final bool enabled;

  /// Forces the stacked (compact) layout.
  ///
  /// When null the widget decides from its own available width:
  /// below [AppNumberFieldMetrics.compactBreakpoint] it stacks the label above the slider.
  final bool? compact;

  @override
  State<AppNumberField> createState() => _AppNumberFieldState();
}

class _AppNumberFieldState extends State<AppNumberField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  String get _displayValue {
    return widget.decimals == 0 ? widget.value.round().toString() : widget.value.toStringAsFixed(widget.decimals);
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _displayValue);
    _focus = FocusNode()
      ..addListener(() {
        if (!_focus.hasFocus) _commit();
      });
  }

  @override
  void didUpdateWidget(covariant AppNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && widget.value != oldWidget.value) {
      _controller.text = _displayValue;
    }
  }

  void _commit() {
    final parsed = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (parsed != null) {
      final lower = math.max(widget.min, parsed);
      final upper = math.min(widget.textMax, lower);
      if (upper != widget.value) widget.onChanged(upper);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_focus.hasFocus) _controller.text = _displayValue;
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = AppNumberFieldStyles.of(context).spec;
    final textScaler = MediaQuery.textScalerOf(context);
    final fontSize = spec.valueStyle.fontSize ?? AppNumberFieldMetrics.fallbackFontSize;
    final valueWidth = AppNumberFieldMetrics.valueWidth * (textScaler.scale(fontSize) / fontSize);

    return AppNumberFieldLayout(
      compact: widget.compact,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppNumberFieldMetrics.labelGap,
        children: [
          Flexible(child: Text(widget.label, style: spec.labelStyle)),
          if (widget.tooltip != null) ...[
            AppTooltip(
              message: widget.tooltip!,
              child: Icon(
                AppIcons.info,
                size: AppNumberFieldMetrics.infoIconSize,
                color: spec.iconColor,
                applyTextScaling: true,
              ),
            ),
          ],
        ],
      ),
      control: Slider(
        value: widget.value.clamp(widget.min, widget.max),
        min: widget.min,
        max: widget.max,
        divisions: math.max(1, ((widget.max - widget.min) * math.pow(10, widget.decimals)).round()),
        onChanged: widget.enabled ? widget.onChanged : null,
      ),
      value: SizedBox(
        width: valueWidth,
        child: TextField(
          controller: _controller,
          focusNode: _focus,
          enabled: widget.enabled,
          textAlign: TextAlign.right,
          textInputAction: TextInputAction.done,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.decimals > 0),
          inputFormatters: [
            if (widget.decimals > 0)
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
            else
              FilteringTextInputFormatter.digitsOnly,
          ],
          style: spec.valueStyle,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppNumberFieldMetrics.fieldPaddingX,
              vertical: AppNumberFieldMetrics.fieldPaddingY,
            ),
          ),
          onSubmitted: (_) => _commit(),
        ),
      ),
      description: widget.description == null ? null : Text(widget.description!, style: spec.descriptionStyle),
    );
  }
}
