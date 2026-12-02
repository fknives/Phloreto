import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget iconsStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  return StoryFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Icons', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'The complete icon vocabulary used by the design system. '
          'Material Symbols Rounded; 16/18/20 px in UI, 24 px for emphasis.',
          style: t.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final icon in AppIcons.all)
              Container(
                width: 112,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadii.smAll,
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  spacing: 4,
                  children: [
                    Icon(icon.$2, size: 22, color: c.textMuted),
                    Text(
                      icon.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySm.copyWith(color: c.textDim),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
