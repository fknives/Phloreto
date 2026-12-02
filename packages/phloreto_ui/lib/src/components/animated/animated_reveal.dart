import 'package:flutter/cupertino.dart';

class AnimatedReveal extends StatefulWidget {
  const AnimatedReveal({
    super.key,
    required this.show,
    required this.child,
    this.childEdgeInsets = const EdgeInsetsGeometry.all(0),
    this.axis = Axis.vertical,
    this.duration = const Duration(milliseconds: 200),
  });

  final bool show;
  final Widget child;
  final Axis axis;
  final Duration duration;
  final EdgeInsetsGeometry childEdgeInsets;

  @override
  State<StatefulWidget> createState() => _AnimatedRevealState();
}

class _AnimatedRevealState extends State<AnimatedReveal> with TickerProviderStateMixin<AnimatedReveal> {
  late final AnimationController _controller;
  late final CurvedAnimation _sizeAnimation;
  late final CurvedAnimation _opacityAnimation;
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
    _sizeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
    );

    _opacityAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
    );
    _isDismissed = !widget.show;
  }

  @override
  void dispose() {
    _controller.dispose();
    _sizeAnimation.dispose();
    _opacityAnimation.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AnimatedReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    if (widget.show != oldWidget.show) {
      if (widget.show) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isDismissed) {
      return const SizedBox.shrink();
    }

    return SizeTransition(
      sizeFactor: _sizeAnimation,
      axis: widget.axis,
      child: FadeTransition(
        opacity: _opacityAnimation,
        child: Padding(padding: widget.childEdgeInsets, child: widget.child),
      ),
    );
  }
}
