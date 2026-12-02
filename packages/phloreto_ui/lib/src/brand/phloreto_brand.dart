import 'package:flutter/material.dart';

import '../theme/theme.dart';
import '../tokens/tokens.dart';
import 'phloreto_mark.dart';

/// Mark + wordmark lockup. Hides the wordmark in compact layouts when requested.
class PhloretoBrand extends StatelessWidget {
  const PhloretoBrand({super.key, this.markSize = 22, this.showWordmark = true});

  final double markSize;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppButtonMetrics.iconGap,
      children: [
        PhloretoMark(size: markSize),
        if (showWordmark) Text('Phloreto', style: context.typography.h3),
      ],
    );
  }
}
