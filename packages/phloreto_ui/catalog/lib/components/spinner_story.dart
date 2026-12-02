import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget spinnerStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;

  return StoryFrame(
    maxWidth: 920,
    alignment: Alignment.topCenter,
    padding: 40,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Petal spinner', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'Three logo petals orbit a stationary centre petal. The centre keeps the gold dot; the orbit is stopped when reduced motion is enabled.',
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 32),
        Center(
          child: AppPanel(
            padding: const EdgeInsets.all(56),
            child: Column(
              spacing: 24,
              children: [
                const PetalSpinner(size: 144),
                Text('144 px', style: t.caps.copyWith(color: c.textDim)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text('Sizes', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 24,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final size in [16.0, 24.0, 32.0, 48.0, 64.0, 96.0])
              Column(
                spacing: 4,
                children: [
                  PetalSpinner(size: size),
                  Text('${size.toInt()}', style: t.bodySm.copyWith(color: c.textDim)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 32),
        Text('Monochrome', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: c.primary, borderRadius: AppRadii.smAll),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  PetalSpinner.tint(size: 20, color: c.onPrimary, scaleWithText: true),
                  Text('Starting sync…', style: t.label.copyWith(color: c.onPrimary)),
                ],
              ),
            ),
            AppButton(label: 'Loading', loading: true, onPressed: () {}),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: c.warning, borderRadius: AppRadii.smAll),
              child: IconTheme(
                data: IconThemeData(color: c.onWarning),
                child: PetalSpinner.inherit(size: 20),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Text('Reduced motion', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: Row(
            spacing: 16,
            children: [
              const PetalSpinner(size: 64),
              Expanded(
                child: Text(
                  'A static frame is shown; the surrounding label still communicates that work is in progress.',
                  style: t.body.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
