import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class StoryFrame extends StatelessWidget {
  const StoryFrame({
    super.key,
    required this.child,
    this.maxWidth = 960,
    this.padding = 24,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final double padding;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.background,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(padding),
        child: Align(
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      ),
    );
  }
}
