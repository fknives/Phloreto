import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../fixtures/fixtures.dart';
import '../story_frame.dart';

const _crop = Rect.fromLTWH(10, 10, 80, 80);
const _source = Size(100, 100);

Widget personPickerRowStory(BuildContext context) {
  const resolver = MockImageResolver();

  final name = context.knobs.string(label: 'Name', initialValue: 'Alice');
  final selected = context.knobs.boolean(label: 'Selected', initialValue: true);
  final showSelection = context.knobs.boolean(label: 'Show selection glyph', initialValue: true);
  final enabled = context.knobs.boolean(label: 'Enabled', initialValue: true);

  return StoryFrame(
    maxWidth: 640,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Person picker row', style: context.typography.h2.copyWith(color: context.colors.text)),
        const SizedBox(height: 4),
        Text(
          'Selection glyph, avatar and name. The caller resolves the name and supplies the tap '
          'action; a trailing slot can show progress or another action.',
          style: context.typography.body.copyWith(color: context.colors.textMuted),
        ),
        const SizedBox(height: 24),

        _heading(context, 'Playground'),
        const SizedBox(height: 12),
        SizedBox(
          width: 420,
          child: AppPersonPickerRow(
            name: name.isEmpty ? ' ' : name,
            image: resolver.resolve(mockFace3),
            crop: _crop,
            imageSize: _source,
            selected: selected,
            showSelection: showSelection,
            enabled: enabled,
            onTap: () {},
          ),
        ),
        const SizedBox(height: 32),

        _heading(context, 'States'),
        Text(
          'Selected and unselected rows keep the same layout; the glyph only changes. '
          'The icon-free variant is for reassign-style pickers.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 420,
          child: Column(
            children: [
              AppPersonPickerRow(
                name: 'Alice',
                image: resolver.resolve(mockFace3),
                crop: _crop,
                imageSize: _source,
                selected: true,
                showSelection: true,
                onTap: () {},
              ),
              AppPersonPickerRow(
                name: 'Bob',
                image: resolver.resolve(mockFace2),
                crop: _crop,
                imageSize: _source,
                showSelection: true,
                onTap: () {},
              ),
              AppPersonPickerRow(
                name: 'Carol',
                image: resolver.resolve(mockFace1),
                crop: _crop,
                imageSize: _source,
                onTap: () {},
              ),
              AppPersonPickerRow(
                name: 'Alexandria Montgomery',
                image: resolver.resolve(mockFace1),
                crop: _crop,
                imageSize: _source,
                showSelection: true,
                trailing: const Icon(Symbols.check_rounded, size: 18),
                onTap: () {},
              ),
              const AppPersonPickerRow(name: 'Unnamed', showSelection: true),
              const AppPersonPickerRow(name: 'Create a new person…', avatarPlaceholder: '+', onTap: null),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _heading(BuildContext context, String text) {
  return Text(text, style: context.typography.h3.copyWith(color: context.colors.text));
}
