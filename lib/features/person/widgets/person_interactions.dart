import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keyboard actions for the person screen.
///
/// The wrapper focuses itself on open, owns the page-level Escape binding,
/// and lets the page restore focus after the name field finishes editing.
class PersonInteractions extends StatelessWidget {
  const PersonInteractions({super.key, required this.child, required this.focusNode, this.onClose});

  final Widget child;
  final FocusNode focusNode;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): ?onClose},
      child: Focus(focusNode: focusNode, autofocus: true, child: child),
    );
  }
}
