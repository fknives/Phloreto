import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// Slide-and-fade transition used for pushed app screens.
///
/// The incoming page slides a little from the right while fading in,
/// the page underneath slides slightly left as it is covered.
/// Both use [AppMotion].
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.base;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return child;
    }

    final enter = animation.drive(CurveTween(curve: AppMotion.enter));
    final covered = secondaryAnimation.drive(CurveTween(curve: AppMotion.standard));

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero).animate(enter),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween<Offset>(begin: Offset.zero, end: const Offset(-0.02, 0)).animate(covered),
          child: child,
        ),
      ),
    );
  }
}
