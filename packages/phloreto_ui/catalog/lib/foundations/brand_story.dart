import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget brandStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  return StoryFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Brand', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text('The brand icon, mono is tintable.', style: t.body.copyWith(color: c.textMuted)),
        const SizedBox(height: 24),
        Wrap(
          spacing: 32,
          runSpacing: 32,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _MarkSample(title: 'Auto', child: PhloretoMark(size: 80)),
            _MarkSample(title: 'Dark', child: PhloretoMark.dark(size: 80)),
            _MarkSample(title: 'Light', child: PhloretoMark.light(size: 80)),
            _MarkSample(title: 'Mono', child: PhloretoMark.monotone(size: 80)),
          ],
        ),
        const SizedBox(height: 32),
        Text('Sizes', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 24,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            for (final size in [16.0, 24.0, 32.0, 48.0, 80.0])
              _MarkSample(
                title: '${size.toInt()}',
                child: PhloretoMark(size: size),
              ),
          ],
        ),
        const SizedBox(height: 32),
        Text('Lockup', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 16),
        const PhloretoBrand(markSize: 30),
        const SizedBox(height: 12),
        Row(
          spacing: 12,
          children: [
            Text('Compact rail', style: t.bodySm.copyWith(color: c.textDim)),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: AppRadii.smAll,
                border: Border.all(color: c.border),
              ),
              child: const PhloretoBrand(markSize: 26, showWordmark: false),
            ),
          ],
        ),
      ],
    ),
  );
}

class _MarkSample extends StatelessWidget {
  const _MarkSample({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 4,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: context.colors.border),
          ),
          child: child,
        ),
        Text(title, style: context.typography.bodySm.copyWith(color: context.colors.textDim)),
      ],
    );
  }
}
