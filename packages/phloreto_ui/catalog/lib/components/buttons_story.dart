import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget buttonsStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  return StoryFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Buttons', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(label: 'Start sync', icon: Symbols.sync_rounded, onPressed: () {}),
            AppButton(label: 'Secondary', variant: AppButtonVariant.secondary, onPressed: () {}),
            AppButton(label: 'Ghost', variant: AppButtonVariant.ghost, onPressed: () {}),
            AppButton(
              label: 'Delete',
              variant: AppButtonVariant.danger,
              icon: Symbols.delete_rounded,
              onPressed: () {},
            ),
            AppButton(
              label: 'Confirm delete',
              variant: AppButtonVariant.dangerFilled,
              icon: Symbols.delete_rounded,
              onPressed: () {},
            ),
            AppButton(label: 'Disabled', onPressed: null),
            AppButton(label: 'Loading', loading: true, onPressed: () {}),
          ],
        ),
        const SizedBox(height: 24),
        Text('Small', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(label: 'Apply', size: AppButtonSize.sm, onPressed: () {}),
            AppButton(label: 'Discard', size: AppButtonSize.sm, variant: AppButtonVariant.secondary, onPressed: () {}),
            AppButton(label: 'Stop', size: AppButtonSize.sm, variant: AppButtonVariant.ghost, onPressed: () {}),
            AppButton(label: 'Delete', size: AppButtonSize.sm, variant: AppButtonVariant.danger, onPressed: () {}),
            AppButton(
              label: 'Confirm',
              size: AppButtonSize.sm,
              variant: AppButtonVariant.dangerFilled,
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Title bar', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              label: 'Merge…',
              size: AppButtonSize.titleBar,
              variant: AppButtonVariant.secondary,
              icon: Symbols.merge_rounded,
              onPressed: () {},
            ),
            AppButton(label: 'Pin', size: AppButtonSize.titleBar, onPressed: () {}),
          ],
        ),
        const SizedBox(height: 24),
        Text('Icon buttons', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Row(
          spacing: 8,
          children: [
            AppIconButton(icon: Symbols.arrow_back_rounded, tooltip: 'Back', onPressed: () {}),
            AppIconButton(
              icon: Symbols.search_rounded,
              tooltip: 'Search',
              onPressed: () {},
              variant: AppButtonVariant.ghost,
            ),
            AppIconButton(icon: Symbols.tune_rounded, tooltip: 'Settings', onPressed: () {}),
            AppIconButton(
              icon: Symbols.delete_rounded,
              tooltip: 'Delete',
              variant: AppButtonVariant.danger,
              onPressed: () {},
            ),
            AppIconButton(
              icon: Symbols.photo_library_rounded,
              tooltip: 'Primary',
              variant: AppButtonVariant.primary,
              onPressed: () {},
            ),
            AppIconButton(
              icon: Symbols.search_rounded,
              tooltip: 'Large icon',
              variant: AppButtonVariant.ghost,
              iconSize: 24,
              onPressed: () {},
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Large', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        AppButton(
          label: 'Select folder…',
          size: AppButtonSize.lg,
          icon: Symbols.folder_open_rounded,
          expanded: true,
          onPressed: () {},
        ),
        const SizedBox(height: 24),
        Text('Expanded', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        AppButton(label: 'Select folder…', icon: Symbols.folder_open_rounded, expanded: true, onPressed: () {}),
        const SizedBox(height: 12),
        AppButton(
          label: 'Delete database',
          icon: Symbols.delete_rounded,
          variant: AppButtonVariant.danger,
          expanded: true,
          onPressed: () {},
        ),
      ],
    ),
  );
}
