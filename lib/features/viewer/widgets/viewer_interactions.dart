import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keyboard actions for the image viewer.
///
/// The wrapper focuses itself on open and maps viewer-level shortcuts to the supplied callbacks.
/// Null callbacks remove the corresponding binding.
class ViewerInteractions extends StatelessWidget {
  const ViewerInteractions({
    super.key,
    required this.child,
    this.onPrevious,
    this.onNext,
    this.onClose,
    this.onToggleDetails,
  });

  final Widget child;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onClose;
  final VoidCallback? onToggleDetails;

  @override
  Widget build(BuildContext context) {
    final bindings = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.arrowLeft): ?onPrevious,
      const SingleActivator(LogicalKeyboardKey.arrowRight): ?onNext,
      const SingleActivator(LogicalKeyboardKey.escape): ?onClose,
      const SingleActivator(LogicalKeyboardKey.keyI): ?onToggleDetails,
    };

    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(autofocus: true, child: child),
    );
  }
}
