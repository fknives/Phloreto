import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../story_frame.dart';

Widget feedbackStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  return StoryFrame(
    maxWidth: 1000,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Feedback', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 16),
        Text('Chips and badges', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const AppChip(label: 'not processed'),
            const AppChip(label: '6 faces', tone: AppChipTone.neutral),
            const AppChip(label: 'pinned', icon: Symbols.push_pin_rounded, tone: AppChipTone.primary),
            const AppChip(label: 'decode error', icon: Symbols.error_rounded, tone: AppChipTone.danger),
            const AppChip(label: 'up to date', icon: Symbols.check_rounded, tone: AppChipTone.success),
            const AppBadge(label: '!'),
            const AppBadge(label: '4', tone: AppChipTone.danger),
          ],
        ),
        const SizedBox(height: 32),
        Text('Tooltip', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        AppTooltip(
          message: 'Tooltips use a measured line length so long explanations wrap instead of spanning the window.',
          child: AppButton(label: 'Hover for tooltip', variant: AppButtonVariant.secondary, onPressed: () {}),
        ),
        const SizedBox(height: 32),
        Text('Inline messages', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const AppInlineMessage(visible: true, message: 'Selected people are merged into the target.'),
            const AppInlineMessage(visible: true, message: 'Face moved to Alice.', tone: AppInlineMessageTone.success),
            const AppInlineMessage(
              visible: true,
              message: 'Grouping settings changed.',
              tone: AppInlineMessageTone.warning,
            ),
            const AppInlineMessage(
              visible: true,
              message: 'Could not merge these people.',
              tone: AppInlineMessageTone.danger,
            ),
            AppInlineMessage(
              visible: true,
              message: 'The folder stays selected; everything returns to “not processed”.',
              tone: AppInlineMessageTone.danger,
              actions: [
                AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.sm,
                  onPressed: () {},
                ),
                AppButton(
                  label: 'Delete',
                  variant: AppButtonVariant.dangerFilled,
                  size: AppButtonSize.sm,
                  onPressed: () {},
                ),
              ],
            ),
            const AppInlineMessage(message: 'Icon-free variant.', showIcon: false, visible: true),
          ],
        ),
        const SizedBox(height: 32),
        Text('Error state', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        AppPanel(
          child: AppErrorState(
            title: 'Could not read this folder',
            message: 'The folder may have moved or you may not have permission to read it.',
            onRetry: () {},
            retryLabel: 'Try again',
          ),
        ),
        const SizedBox(height: 24),
        Text('Inline error', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        AppPanel(
          child: AppErrorState.inline(
            title: 'Could not read this folder',
            message: 'The folder may have moved or you may not have permission to read it.',
            onRetry: () {},
            retryLabel: 'Try again',
            secondary: AppButton(
              label: 'Choose another folder…',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
          ),
        ),
      ],
    ),
  );
}
