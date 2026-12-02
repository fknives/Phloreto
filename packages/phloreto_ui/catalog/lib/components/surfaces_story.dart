import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget surfacesStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  return StoryFrame(
    maxWidth: 1100,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text('Surfaces', style: t.h2.copyWith(color: c.text)),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text('Panel', style: t.h3.copyWith(color: c.text)),
              Text(
                'Panels hold grouped content on the surface colour with a 1px border.',
                style: t.body.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Meter', style: t.h3.copyWith(color: c.text)),
              const SizedBox(height: 12),
              const AppMeter(value: 0.38),
              const SizedBox(height: 8),
              Text('1,200 / 1,234 · 38%', style: t.bodySm.copyWith(color: c.textMuted)),
            ],
          ),
        ),
      ],
    ),
  );
}
