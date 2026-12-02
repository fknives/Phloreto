import 'package:flutter/material.dart';

class SyncStatsGrid extends StatelessWidget {
  const SyncStatsGrid({super.key, required this.compact, required this.cards});

  final bool compact;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final columns = compact ? 2 : 3;
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final card in cards) SizedBox(width: width, child: card)],
        );
      },
    );
  }
}
