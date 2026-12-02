import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';

/// The layout used by `AppNumberField`.
///
/// The inline layout keeps [label], [control] and [value] on one row.
/// The compact layout puts [label] and [value] on a header row with [control] underneath.
///
/// When [compact] is null the layout follows its own available width, so it adapts to the space it is given.
class AppNumberFieldLayout extends StatelessWidget {
  const AppNumberFieldLayout({
    super.key,
    required this.label,
    required this.control,
    required this.value,
    this.description,
    this.compact,
  });

  final Widget label;
  final Widget control;
  final Widget value;

  /// Optional supporting text rendered under both layouts.
  final Widget? description;

  /// Forces the compact layout. Null lets the layout decide from its available width.
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textScale = textScaler.scale(AppNumberFieldMetrics.fallbackFontSize) / AppNumberFieldMetrics.fallbackFontSize;

    return LayoutBuilder(
      builder: (context, constraints) {
        final breakpoint = AppNumberFieldMetrics.compactBreakpoint * textScale;
        final isCompact = compact ?? constraints.maxWidth < breakpoint;
        final arrangement = isCompact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppNumberFieldMetrics.compactStackGap,
                children: [
                  Row(
                    spacing: AppNumberFieldMetrics.compactHeaderGap,
                    children: [
                      Expanded(child: label),
                      value,
                    ],
                  ),
                  control,
                ],
              )
            : Row(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: AppNumberFieldMetrics.labelMinWidth,
                      maxWidth: AppNumberFieldMetrics.labelMaxWidth,
                    ),
                    child: label,
                  ),
                  const SizedBox(width: AppNumberFieldMetrics.inlineLabelGap),
                  Expanded(child: control),
                  const SizedBox(width: AppNumberFieldMetrics.inlineValueGap),
                  value,
                ],
              );

        return Padding(
          padding: EdgeInsets.symmetric(
            vertical: isCompact ? AppNumberFieldMetrics.compactPaddingY : AppNumberFieldMetrics.inlinePaddingY,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppNumberFieldMetrics.descriptionGap,
            children: [arrangement, ?description],
          ),
        );
      },
    );
  }
}
