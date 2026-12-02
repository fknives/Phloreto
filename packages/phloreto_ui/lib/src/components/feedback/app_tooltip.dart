import 'package:flutter/material.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';

/// Tooltip with a readable line-length limit.
///
/// The max width is the rendered font size times the em-width ratio of `M`
/// (see [AppTooltipMetrics.emScale]), multiplied by [maxCharacters].
class AppTooltip extends StatelessWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.maxCharacters = AppTooltipMetrics.maxCharacters,
  });

  final String message;
  final Widget child;
  final int maxCharacters;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).tooltipTheme.textStyle ?? context.typography.bodySm;
    final fontSize = style.fontSize ?? AppTooltipMetrics.fallbackFontSize;
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(fontSize);

    return Tooltip(
      message: message,
      constraints: BoxConstraints(maxWidth: scaledFontSize * AppTooltipMetrics.emScale * maxCharacters),
      child: child,
    );
  }
}
