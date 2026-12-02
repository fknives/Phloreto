import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget typographyStory(BuildContext context) {
  final t = context.typography;
  final c = context.colors;
  final styles = <(String, TextStyle, String)>[
    ('display', t.display, 'Welcome to Phloreto'),
    ('h1', t.h1, 'Photos'),
    ('h2', t.h2, 'People'),
    ('h3', t.h3, 'Merge persons'),
    ('bodyLg', t.bodyLg, 'Pick a folder to get started. Your photos stay on this machine.'),
    ('body', t.body, 'The quick brown fox jumps over the lazy dog.'),
    ('bodySm', t.bodySm, '12 images · pinned · 34 faces across the library'),
    ('label', t.label, 'SELECT FOLDER'),
    ('caps', t.caps, 'LIBRARY'),
    ('stat', t.stat, '1,234'),
  ];

  return StoryFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Typography', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text('Inter variable, tabular figures on stats.', style: t.body.copyWith(color: c.textMuted)),
        const SizedBox(height: 24),
        for (final style in styles) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: Text(
                  style.$1,
                  style: t.bodySm.copyWith(color: c.textDim, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(style.$3, style: style.$2.copyWith(color: c.text)),
                    Text(
                      '${style.$2.fontSize?.toStringAsFixed(1)} / ${style.$1 == 'display' ? 44 : style.$2.height}',
                      style: t.bodySm.copyWith(color: c.textDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: c.border),
          const SizedBox(height: 16),
        ],
      ],
    ),
  );
}
