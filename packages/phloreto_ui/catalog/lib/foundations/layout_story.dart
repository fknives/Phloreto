import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget layoutStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  final layouts = [AppLayout.compact, AppLayout.medium, AppLayout.expanded, AppLayout.wide];
  final radii = <(String, double)>[
    ('xs', AppRadii.xs),
    ('sm', AppRadii.sm),
    ('md', AppRadii.md),
    ('lg', AppRadii.lg),
    ('xl', AppRadii.xl),
    ('full', AppRadii.full),
  ];

  return StoryFrame(
    maxWidth: 1120,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Layout', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'One immutable layout object per width class. Page, card, section and grid spacing are semantic and responsive.',
          style: t.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [for (final layout in layouts) SizedBox(width: 250, child: _LayoutCard(layout: layout))],
        ),
        const SizedBox(height: 24),
        Text(
          'Component internals use named metrics such as AppButtonMetrics and AppChipMetrics. There is no global t-shirt spacing scale.',
          style: t.body.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 32),
        Text('Radii', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text('Petal roundness: no sharp corners.', style: t.body.copyWith(color: c.textMuted)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final radius in radii)
              Column(
                spacing: 4,
                children: [
                  Container(
                    width: 96,
                    height: 72,
                    decoration: BoxDecoration(
                      color: c.primaryWash,
                      border: Border.all(color: c.primaryBorder),
                      borderRadius: BorderRadius.circular(radius.$2 > 100 ? 36 : radius.$2),
                    ),
                  ),
                  Text(radius.$1, style: t.bodySm.copyWith(color: c.textMuted)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Control sizes', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(label: 'Small · 32', size: AppButtonSize.sm, onPressed: () {}),
            AppButton(label: 'Medium · 36', onPressed: () {}),
          ],
        ),
      ],
    ),
  );
}

class _LayoutCard extends StatelessWidget {
  const _LayoutCard({required this.layout});

  final AppLayout layout;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    final rows = <(String, String)>[
      ('pagePadding', _number(layout.pagePadding)),
      ('cardPadding', _number(layout.cardPadding)),
      ('sectionGap', _number(layout.sectionGap)),
      ('gridGap', _number(layout.gridGap)),
      ('photoColumns', '${layout.photoColumns}'),
      ('railWidth', _number(layout.railWidth)),
      ('pickerPaneMaxWidth', _number(layout.pickerPaneMaxWidth)),
      ('formMaxWidth', _number(layout.formMaxWidth)),
      ('formStackBreakpoint', _number(layout.formStackBreakpoint)),
    ];

    return AppPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(layout.widthClass.name, style: t.h3.copyWith(color: c.text)),
          const SizedBox(height: 4),
          Text('>= ${_breakpoint(layout.widthClass)} px', style: t.bodySm.copyWith(color: c.textDim)),
          const SizedBox(height: 12),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(row.$1, style: t.bodySm.copyWith(color: c.textMuted)),
                  ),
                  Text(row.$2, style: t.bodySm.copyWith(color: c.text)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _number(double value) => value == value.roundToDouble() ? '${value.toInt()}' : '$value';

  String _breakpoint(AppWidthClass widthClass) {
    return switch (widthClass) {
      AppWidthClass.compact => '0',
      AppWidthClass.medium => '900',
      AppWidthClass.expanded => '1200',
      AppWidthClass.wide => '1520',
    };
  }
}
