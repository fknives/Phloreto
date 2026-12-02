import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../story_frame.dart';

enum _SlideDirection {
  right('Right', Offset(1, 0)),
  left('Left', Offset(-1, 0)),
  up('Up', Offset(0, -1)),
  down('Down', Offset(0, 1));

  const _SlideDirection(this.label, this.offset);

  final String label;
  final Offset offset;
}

Widget animatedSlideStory(BuildContext context) {
  final duration = context.knobs.duration(
    label: 'Duration',
    initialValue: AppMotion.base,
    units: const {DurationUnit.milliseconds, DurationUnit.seconds},
  );
  final direction = context.knobs.object.dropdown<_SlideDirection>(
    label: 'Direction',
    options: _SlideDirection.values,
    initialOption: _SlideDirection.right,
    labelBuilder: (direction) => direction.label,
  );

  return StoryFrame(
    maxWidth: 720,
    child: _AnimatedSlideDemo(duration: duration, direction: direction),
  );
}

class _AnimatedSlideDemo extends StatefulWidget {
  const _AnimatedSlideDemo({required this.duration, required this.direction});

  final Duration duration;
  final _SlideDirection direction;

  @override
  State<_AnimatedSlideDemo> createState() => _AnimatedSlideDemoState();
}

class _AnimatedSlideDemoState extends State<_AnimatedSlideDemo> {
  bool _show = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    final alignment = switch (widget.direction) {
      _SlideDirection.right => Alignment.centerRight,
      _SlideDirection.left => Alignment.centerLeft,
      _SlideDirection.up => Alignment.topCenter,
      _SlideDirection.down => Alignment.bottomCenter,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Animated slide', style: t.h2.copyWith(color: c.text)),
        const SizedBox(height: 8),
        Text(
          'A child slides in from a fractional offset and out again. The widget keeps the child mounted '
          'until the exit finishes.',
          style: t.bodyLg.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: 24),
        AppButton(
          label: _show ? 'Hide' : 'Show',
          icon: _show ? Symbols.visibility_off_rounded : Symbols.visibility_rounded,
          onPressed: () => setState(() => _show = !_show),
        ),
        const SizedBox(height: 24),
        Container(
          height: 280,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.background,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: c.border),
          ),
          child: Align(
            alignment: alignment,
            child: AnimatedSlideReveal(
              show: _show,
              offset: widget.direction.offset,
              duration: widget.duration,
              child: const _SlidingPanel(),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlidingPanel extends StatelessWidget {
  const _SlidingPanel();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typography;
    return SizedBox(
      width: 240,
      height: 160,
      child: AppPanel(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text('Sliding panel', style: t.h3.copyWith(color: c.text)),
            Text('Uses AnimatedSlideReveal with a fractional offset.', style: t.bodySm.copyWith(color: c.textMuted)),
          ],
        ),
      ),
    );
  }
}
