import 'package:flutter/widgets.dart';

import '../../tokens/tokens.dart';

/// A slide-in/slide-out transition that keeps its child mounted until the exit animation completes.
///
/// [offset] is the hidden position as a fraction of the child's size:
/// `Offset(1, 0)` slides in from the right,
/// `Offset(-1, 0)` from the left,
/// `Offset(0, -1)` from above and
/// `Offset(0, 1)` from below.
class AnimatedSlideReveal extends StatefulWidget {
  const AnimatedSlideReveal({
    super.key,
    required this.show,
    required this.child,
    this.offset = const Offset(1, 0),
    this.duration = AppMotion.base,
    this.curve = AppMotion.enter,
    this.reverseCurve = AppMotion.exit,
  });

  final bool show;
  final Widget child;
  final Offset offset;
  final Duration duration;
  final Curve curve;
  final Curve reverseCurve;

  @override
  State<AnimatedSlideReveal> createState() => _AnimatedSlideRevealState();
}

class _AnimatedSlideRevealState extends State<AnimatedSlideReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late Animation<Offset> _position;
  bool _isDismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      animationBehavior: AnimationBehavior.normal,
      value: widget.show ? 1.0 : 0.0,
    );
    _controller.addStatusListener((_) {
      final isDismissed = _controller.isDismissed;
      if (isDismissed != _isDismissed) {
        setState(() {
          _isDismissed = isDismissed;
        });
      }
    });
    _curve = CurvedAnimation(parent: _controller, curve: widget.curve, reverseCurve: widget.reverseCurve);
    _position = _tween(widget.offset);
    _isDismissed = !widget.show;
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AnimatedSlideReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    _curve.curve = widget.curve;
    _curve.reverseCurve = widget.reverseCurve;
    if (widget.offset != oldWidget.offset) {
      _position = _tween(widget.offset);
    }
    if (widget.show != oldWidget.show) {
      if (widget.show) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  Animation<Offset> _tween(Offset offset) {
    return Tween<Offset>(begin: offset, end: Offset.zero).animate(_curve);
  }

  @override
  Widget build(BuildContext context) {
    if (_isDismissed) {
      return const SizedBox.shrink();
    }

    return SlideTransition(position: _position, child: widget.child);
  }
}
