import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../story_frame.dart';

Widget textFieldStory(BuildContext context) {
  final label = context.knobs.string(label: 'Label', initialValue: 'Name');
  final hint = context.knobs.string(label: 'Hint', initialValue: 'Unnamed');
  final size = context.knobs.object.dropdown<AppTextFieldSize>(
    label: 'Size',
    options: AppTextFieldSize.values,
    initialOption: AppTextFieldSize.form,
    labelBuilder: (value) => switch (value) {
      AppTextFieldSize.title => 'Title',
      AppTextFieldSize.form => 'Form',
    },
  );
  final widthLabel = context.knobs.object.dropdown<String>(
    label: 'Width',
    options: const ['Size default', 'Small (12)', 'Medium (24)', 'Large (36)', 'Expanded'],
    initialOption: 'Size default',
  );
  final width = switch (widthLabel) {
    'Small (12)' => AppTextFieldWidth.small,
    'Medium (24)' => AppTextFieldWidth.medium,
    'Large (36)' => AppTextFieldWidth.large,
    'Expanded' => AppTextFieldWidth.expanded,
    _ => null,
  };
  final muted = context.knobs.boolean(label: 'Muted value', initialValue: false);
  final enabled = context.knobs.boolean(label: 'Enabled', initialValue: true);

  return StoryFrame(
    maxWidth: 760,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Text field', style: context.typography.h2.copyWith(color: context.colors.text)),
        const SizedBox(height: 4),
        Text(
          'One field with a title size (person header) and a form size. Widths are character-based '
          'so they scale with text size; the label always floats.',
          style: context.typography.body.copyWith(color: context.colors.textMuted),
        ),
        const SizedBox(height: 24),

        _heading(context, 'Playground'),
        Text(
          'Knobs drive the field below. Type in it to check focus, the floating label and the '
          'muted value.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 420,
          child: _Playground(label: label, hint: hint, size: size, width: width, muted: muted, enabled: enabled),
        ),
        const SizedBox(height: 32),

        _heading(context, 'Character widths'),
        Text(
          'Small, medium and large are fixed character counts; custom pins an exact logical width. '
          'Expanded fills the parent.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _labeled(
              context,
              'small',
              const _SampleField(text: 'Alice', width: AppTextFieldWidth.small, hintText: '12 chars'),
            ),
            _labeled(
              context,
              'medium',
              const _SampleField(text: 'Alice', width: AppTextFieldWidth.medium, hintText: '24 chars'),
            ),
            _labeled(
              context,
              'large',
              const _SampleField(text: 'Alice', width: AppTextFieldWidth.large, hintText: '36 chars'),
            ),
            _labeled(
              context,
              'custom 220',
              const _SampleField(
                text: 'Alice',
                width: AppTextFieldWidth.custom,
                customWidth: 220,
                hintText: 'exact width',
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        _heading(context, 'Title size'),
        Text(
          'The person header field: no label, medium width, muted when the person is unnamed.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _labeled(
              context,
              'named',
              const _SampleField(text: 'Alice', size: AppTextFieldSize.title, width: AppTextFieldWidth.medium),
            ),
            _labeled(
              context,
              'unnamed',
              const _SampleField(
                size: AppTextFieldSize.title,
                width: AppTextFieldWidth.medium,
                muted: true,
                hintText: 'Unnamed',
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        _heading(context, 'Form states'),
        Text(
          'Disabled and labelled form fields use the same spec as every other form input.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              const _SampleField(text: 'Alice', labelText: 'Name'),
              const _SampleField(text: 'Alice', labelText: 'Name', enabled: false),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Playground extends StatefulWidget {
  const _Playground({
    required this.label,
    required this.hint,
    required this.size,
    required this.width,
    required this.muted,
    required this.enabled,
  });

  final String label;
  final String hint;
  final AppTextFieldSize size;
  final AppTextFieldWidth? width;
  final bool muted;
  final bool enabled;

  @override
  State<_Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<_Playground> {
  final TextEditingController _controller = TextEditingController(text: 'Alice');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: _controller,
      labelText: widget.label.isEmpty ? null : widget.label,
      hintText: widget.hint.isEmpty ? null : widget.hint,
      size: widget.size,
      width: widget.width,
      muted: widget.muted,
      enabled: widget.enabled,
    );
  }
}

class _SampleField extends StatefulWidget {
  const _SampleField({
    this.text,
    this.labelText,
    this.hintText,
    this.size = AppTextFieldSize.form,
    this.width,
    this.customWidth,
    this.muted = false,
    this.enabled = true,
  });

  final String? text;
  final String? labelText;
  final String? hintText;
  final AppTextFieldSize size;
  final AppTextFieldWidth? width;
  final double? customWidth;
  final bool muted;
  final bool enabled;

  @override
  State<_SampleField> createState() => _SampleFieldState();
}

class _SampleFieldState extends State<_SampleField> {
  late final TextEditingController _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: _controller,
      labelText: widget.labelText,
      hintText: widget.hintText,
      size: widget.size,
      width: widget.width,
      customWidth: widget.customWidth,
      muted: widget.muted,
      enabled: widget.enabled,
    );
  }
}

Widget _heading(BuildContext context, String text) {
  return Text(text, style: context.typography.h3.copyWith(color: context.colors.text));
}

Widget _labeled(BuildContext context, String label, Widget child) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(label, style: context.typography.caps.copyWith(color: context.colors.textDim)),
      child,
    ],
  );
}
