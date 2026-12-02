import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Cross-fades the active shell branch while keeping every branch mounted.
class CrossFadeBranchContainer extends StatelessWidget {
  const CrossFadeBranchContainer({super.key, required this.currentIndex, required this.children});

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var index = 0; index < children.length; index++)
          AnimatedOpacity(
            opacity: index == currentIndex ? 1.0 : 0.0,
            duration: AppMotion.base,
            curve: AppMotion.standard,
            child: ExcludeSemantics(
              excluding: index != currentIndex,
              child: ExcludeFocus(
                excluding: index != currentIndex,
                child: IgnorePointer(
                  ignoring: index != currentIndex,
                  child: TickerMode(enabled: index == currentIndex, child: children[index]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
