import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'screen_placeholder.dart';

class RoutePlaceholder extends StatelessWidget {
  const RoutePlaceholder({super.key, required this.title, required this.round, this.onBack, this.message});

  final String title;
  final String round;
  final VoidCallback? onBack;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Column(
        children: [
          AppTitleBar(title: title, onBack: onBack, backTooltip: context.l.back),
          Expanded(
            child: ScreenPlaceholder(title: title, round: round, message: message ?? context.l.routePlaceholderMessage),
          ),
        ],
      ),
    );
  }
}
