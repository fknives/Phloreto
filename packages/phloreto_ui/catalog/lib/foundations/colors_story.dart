import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget colorsStory(BuildContext context) {
  final c = context.colors;
  final tokens = <(String, Color, String)>[
    ('background', c.background, 'app canvas'),
    ('surface', c.surface, 'panels, cards'),
    ('surfaceRaised', c.surfaceRaised, 'raised panels, menus'),
    ('border', c.border, 'dividers'),
    ('borderStrong', c.borderStrong, 'controls, focusable edges'),
    ('text', c.text, 'primary copy'),
    ('textMuted', c.textMuted, 'secondary copy'),
    ('textDim', c.textDim, 'hints'),
    ('primary', c.primary, 'CTA, active, brand'),
    ('onPrimary', c.onPrimary, 'copy on primary'),
    ('primaryHover', c.primaryHover, 'primary hover'),
    ('primaryWash', c.primaryWash, 'selection wash'),
    ('success', c.success, 'sync/success, logo leaf'),
    ('onSuccess', c.onSuccess, 'copy on success'),
    ('successText', c.successText, 'success copy'),
    ('warning', c.warning, 'attention fill'),
    ('warningText', c.warningText, 'warning copy'),
    ('danger', c.danger, 'destructive fill/icon'),
    ('onDanger', c.onDanger, 'copy on danger'),
    ('dangerText', c.dangerText, 'danger copy'),
    ('focusRing', c.focusRing, 'keyboard focus'),
    ('skeleton', c.skeleton, 'loading'),
    ('scrim', c.scrim, 'overlay scrim'),
  ];

  return StoryFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Color tokens', style: context.typography.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'Semantic names, not raw hex. Switch the theme addon to verify both modes.',
          style: context.typography.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final token in tokens)
              SizedBox(
                width: 220,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(color: c.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: token.$2,
                          borderRadius: AppRadii.smAll,
                          border: Border.all(color: c.borderStrong),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(token.$1, style: context.typography.label.copyWith(color: c.text)),
                      Text(
                        '#${token.$2.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}',
                        style: context.typography.bodySm.copyWith(
                          color: c.textDim,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(token.$3, style: context.typography.bodySm.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
