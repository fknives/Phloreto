import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../fixtures/fixtures.dart';
import '../story_frame.dart';

Widget navigationStory(BuildContext context) {
  final c = context.colors;
  final t = context.typography;
  final compact = context.knobs.boolean(label: 'Compact rail', initialValue: false);
  return StoryFrame(
    maxWidth: 1100,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Navigation', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 16),
        Text(compact ? 'Compact rail' : 'Full rail', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        SizedBox(
          height: compact ? 420 : 620,
          child: Row(
            children: [
              _RailDemo(compact: compact),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(color: c.border),
                  ),
                  child: Center(
                    child: Text('Content', style: t.body.copyWith(color: c.textDim)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Text('Title bar', style: t.h3.copyWith(color: c.text)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: AppRadii.mdAll,
          child: Column(
            children: [
              AppTitleBar(title: 'Photos'),
              AppTitleBar(
                title: 'IMG_1042.jpg',
                onBack: () {},
                backTooltip: 'Back',
                actions: [
                  AppButton(label: '‹', size: AppButtonSize.sm, variant: AppButtonVariant.ghost, onPressed: () {}),
                  AppButton(label: '›', size: AppButtonSize.sm, variant: AppButtonVariant.ghost, onPressed: () {}),
                ],
              ),
              AppTitleBar(
                title: 'Alice',
                onBack: () {},
                backTooltip: 'Back',
                leading: const CircleAvatar(backgroundImage: AssetImage(mockFace3), radius: AppSizes.avatarSm / 2),
                actions: [
                  AppButton(
                    label: 'Merge…',
                    size: AppButtonSize.titleBar,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RailDemo extends StatefulWidget {
  const _RailDemo({required this.compact});

  final bool compact;

  @override
  State<_RailDemo> createState() => _RailDemoState();
}

class _RailDemoState extends State<_RailDemo> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return AppRail(
      compact: widget.compact,
      width: widget.compact ? AppLayout.compact.railWidth : AppLayout.medium.railWidth,
      selectedIndex: _selected,
      onSelect: (index) => setState(() => _selected = index),
      version: 'v0.1.0',
      themeModeLabel: _themeModeLabel,
      progress: 0.38,
      progressLabel: '1,200 / 1,234',
      items: const [
        AppRailItem(icon: Symbols.photo_library_rounded, label: 'Photos'),
        AppRailItem(icon: Symbols.people_rounded, label: 'People'),
        AppRailItem(icon: Symbols.sync_rounded, label: 'Sync', badgeLabel: "4"),
      ],
    );
  }
}

String _themeModeLabel(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => 'Theme: system',
    ThemeMode.light => 'Theme: light',
    ThemeMode.dark => 'Theme: dark',
  };
}
