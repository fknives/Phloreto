import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../story_frame.dart';

enum _NumberFieldLayout { automatic, compact, inline }

Widget numberFieldStory(BuildContext context) {
  final label = context.knobs.string(label: 'Label', initialValue: 'min score');
  final description = context.knobs.string(
    label: 'Description',
    initialValue: 'Filters detections by confidence. Higher values reduce false positives but can miss faces.',
  );
  final tooltip = context.knobs.string(
    label: 'Tooltip',
    initialValue: 'Technical explanation shown from the info icon.',
  );
  final initialValue = context.knobs.double.input(label: 'Initial value', initialValue: 0.7);
  final firstBound = context.knobs.double.input(label: 'Slider bound A', initialValue: 0.1);
  final secondBound = context.knobs.double.input(label: 'Slider bound B', initialValue: 0.95);
  final min = math.min(firstBound, secondBound);
  final rawMax = math.max(firstBound, secondBound);
  final max = rawMax <= min ? min + 0.01 : rawMax;
  final decimals = context.knobs.int.slider(label: 'Decimals', initialValue: 2, min: 0, max: 2);
  final allowAboveSlider = context.knobs.boolean(label: 'Typed value may exceed slider', initialValue: false);
  final enabled = context.knobs.boolean(label: 'Enabled', initialValue: true);
  final layout = context.knobs.object.dropdown<_NumberFieldLayout>(
    label: 'Layout',
    options: _NumberFieldLayout.values,
    initialOption: _NumberFieldLayout.automatic,
    labelBuilder: (layout) => switch (layout) {
      _NumberFieldLayout.automatic => 'Automatic (by width)',
      _NumberFieldLayout.compact => 'Compact (stacked)',
      _NumberFieldLayout.inline => 'Inline',
    },
  );

  return StoryFrame(
    child: _NumberFieldStory(
      key: ValueKey('$label|$initialValue|$min|$max|$decimals|$allowAboveSlider|$enabled|$layout'),
      label: label,
      description: description,
      tooltip: tooltip,
      initialValue: initialValue.clamp(min, max).toDouble(),
      min: min,
      max: max,
      decimals: decimals,
      textMax: allowAboveSlider ? double.infinity : max,
      enabled: enabled,
      compact: switch (layout) {
        _NumberFieldLayout.automatic => null,
        _NumberFieldLayout.compact => true,
        _NumberFieldLayout.inline => false,
      },
    ),
  );
}

class _NumberFieldStory extends StatefulWidget {
  const _NumberFieldStory({
    super.key,
    required this.label,
    required this.description,
    required this.tooltip,
    required this.initialValue,
    required this.min,
    required this.max,
    required this.decimals,
    required this.textMax,
    required this.enabled,
    required this.compact,
  });

  final String label;
  final String description;
  final String tooltip;
  final double initialValue;
  final double min;
  final double max;
  final int decimals;
  final double? textMax;
  final bool enabled;
  final bool? compact;

  @override
  State<_NumberFieldStory> createState() => _NumberFieldStoryState();
}

class _NumberFieldStoryState extends State<_NumberFieldStory> {
  late double _value = widget.initialValue;

  @override
  Widget build(BuildContext context) {
    return AppNumberField(
      label: widget.label,
      description: widget.description,
      tooltip: widget.tooltip,
      value: _value,
      min: widget.min,
      max: widget.max,
      decimals: widget.decimals,
      textMax: widget.textMax,
      enabled: widget.enabled,
      compact: widget.compact,
      onChanged: (value) => setState(() => _value = value),
    );
  }
}
