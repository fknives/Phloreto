import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../fixtures/fixtures.dart';
import '../story_frame.dart';

const _faces = [mockFace3, mockFace2, mockFace1, mockFace1, mockFace2, mockFace3, mockFace1];
const _crop = Rect.fromLTWH(10, 10, 80, 80);
const _source = Size(100, 100);

const _shortNames = ['Bob', 'Carol', 'Dave', 'Erin', 'Frank', 'Grace'];
const _longNames = [
  'Bartholomew Fitzgerald',
  'Cunningham Devereux',
  'Alexandria Montgomery',
  'Percival Winterbottom',
  'Evangeline Hartford',
  'Maximilian Ashworth',
];

Widget mergePreviewStory(BuildContext context) {
  const resolver = MockImageResolver();

  final sourceCount = context.knobs.int.slider(label: 'Sources', initialValue: 2, min: 0, max: 10);
  final longNames = context.knobs.boolean(label: 'Long names', initialValue: false);
  final showImages = context.knobs.boolean(label: 'Show avatar images', initialValue: true);

  AppMergePerson person(String name, int index, {bool withImage = true}) {
    final image = withImage ? resolver.resolve(_faces[index % _faces.length]) : null;
    return AppMergePerson(
      name: name,
      image: image,
      crop: image == null ? null : _crop,
      imageSize: image == null ? null : _source,
    );
  }

  final names = longNames ? _longNames : _shortNames;
  final sources = [
    for (var index = 0; index < sourceCount; index++)
      person(
        '${names[index % names.length]}${index >= names.length ? ' ${index + 1}' : ''}',
        index,
        withImage: showImages,
      ),
  ];

  List<AppMergePerson> sample(int count) => [
    for (var index = 0; index < count; index++)
      person('${_shortNames[index % _shortNames.length]}${index >= _shortNames.length ? ' ${index + 1}' : ''}', index),
  ];

  return StoryFrame(
    maxWidth: 760,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Merge preview', style: context.typography.h2.copyWith(color: context.colors.text)),
        const SizedBox(height: 4),
        Text(
          'Target on the left, sources on the right. Avatars overlap; from the fourth source on, '
          'the last circle shows the hidden count and the names are comma-joined.',
          style: context.typography.body.copyWith(color: context.colors.textMuted),
        ),
        const SizedBox(height: 24),

        _heading(context, 'Playground'),
        Text(
          'The knobs drive the preview below. Long names exercise the ~64-character wrap cap.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        _sample(
          context,
          '$sourceCount source${sourceCount == 1 ? '' : 's'}',
          AppMergePreview(
            target: person('Alice', 0, withImage: showImages),
            sources: sources,
          ),
        ),
        const SizedBox(height: 32),

        _heading(context, 'Source counts'),
        Text(
          'Zero keeps only the target. Four or more collapse to two avatars and a +N circle; '
          'every name is still listed.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        for (final (label, count) in const [
          ('No sources', 0),
          ('One source', 1),
          ('Two sources', 2),
          ('Three sources', 3),
          ('Four sources (+2)', 4),
          ('Ten sources (+8)', 10),
        ]) ...[
          _sample(context, label, AppMergePreview(target: person('Alice', 0), sources: sample(count))),
          const SizedBox(height: 16),
        ],

        _heading(context, 'Long names'),
        Text(
          'The joined list wraps once it reaches roughly 64 characters instead of widening the row.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        _sample(
          context,
          'Four long names',
          AppMergePreview(
            target: person('Alice', 0),
            sources: [for (var index = 0; index < 4; index++) person(_longNames[index], index)],
          ),
        ),
        const SizedBox(height: 32),

        _heading(context, 'Unnamed people'),
        Text(
          'The caller supplies the display name, so the preview never invents copy.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        _sample(
          context,
          'Unnamed source',
          AppMergePreview(
            target: person('Alice', 0),
            sources: [person('Unnamed', 1, withImage: false), person('Bob', 2)],
          ),
        ),
      ],
    ),
  );
}

Widget _heading(BuildContext context, String text) {
  return Text(text, style: context.typography.h3.copyWith(color: context.colors.text));
}

Widget _sample(BuildContext context, String label, Widget child) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(label, style: context.typography.caps.copyWith(color: context.colors.textDim)),
      SizedBox(width: 640, child: child),
    ],
  );
}
