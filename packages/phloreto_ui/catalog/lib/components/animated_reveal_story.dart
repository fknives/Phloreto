import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../story_frame.dart';

Widget animatedRevealStory(BuildContext context) {
  final duration = context.knobs.duration(
    label: 'Duration',
    initialValue: const Duration(milliseconds: 200),
    units: const {DurationUnit.milliseconds, DurationUnit.seconds},
  );

  return StoryFrame(maxWidth: 720, child: _AnimatedRevealDemo(duration: duration));
}

class _AnimatedRevealDemo extends StatefulWidget {
  const _AnimatedRevealDemo({required this.duration});

  final Duration duration;

  @override
  State<_AnimatedRevealDemo> createState() => _AnimatedRevealDemoState();
}

class _AnimatedRevealDemoState extends State<_AnimatedRevealDemo> {
  bool _show = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Animated reveal', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'One show flag drives both reveals. The horizontal reveal grows its box and pushes the '
          'static box across; the vertical reveal does the same downward. Size and opacity animate '
          'together.',
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        AppButton(
          label: _show ? 'Hide both' : 'Show both',
          icon: _show ? Symbols.visibility_off_rounded : Symbols.visibility_rounded,
          onPressed: () => setState(() => _show = !_show),
        ),
        const SizedBox(height: 24),
        AppPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              _Section(
                title: 'Horizontal',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedReveal(
                      show: _show,
                      axis: Axis.horizontal,
                      duration: widget.duration,
                      childEdgeInsets: EdgeInsetsGeometry.only(right: 12),
                      child: _ColoredBox(width: 140, height: 56, label: 'Animated box'),
                    ),
                    const _SizedBoxTile(width: 280, height: 56, label: 'Static box'),
                  ],
                ),
              ),
              _Section(
                title: 'Vertical',
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    AnimatedReveal(
                      show: _show,
                      axis: Axis.vertical,
                      duration: widget.duration,
                      childEdgeInsets: EdgeInsetsGeometry.only(bottom: 12),
                      child: _ColoredBox(width: 280, height: 56, label: 'Animated box'),
                    ),
                    const _SizedBoxTile(width: 280, height: 56, label: 'Static box'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(title, style: t.label.copyWith(color: c.textMuted)),
        child,
      ],
    );
  }
}

class _ColoredBox extends StatelessWidget {
  const _ColoredBox({required this.width, required this.height, required this.label});

  final double width;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primary, borderRadius: AppRadii.smAll),
      child: Text(label, style: t.bodySm.copyWith(color: c.onPrimary)),
    );
  }
}

class _SizedBoxTile extends StatelessWidget {
  const _SizedBoxTile({required this.width, required this.height, required this.label});

  final double width;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surfaceRaised,
          borderRadius: AppRadii.smAll,
          border: Border.all(color: c.borderStrong),
        ),
        child: Center(
          child: Text(label, style: t.bodySm.copyWith(color: c.textMuted)),
        ),
      ),
    );
  }
}
