import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import '../feedback/app_tooltip.dart';
import 'app_stat_card_styles.dart';

/// A compact key/value summary card with optional helper text and tooltip.
class AppStatCard extends StatelessWidget {
  const AppStatCard({super.key, required this.label, required this.value, this.description, this.tooltip});

  final String label;
  final String value;

  /// Optional helper line below the value.
  final String? description;

  /// Optional explanation shown from an info icon next to the label.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final spec = AppStatCardStyles.of(context).spec;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppStatCardMetrics.paddingX,
        vertical: AppStatCardMetrics.paddingY,
      ),
      decoration: BoxDecoration(
        color: spec.background,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: spec.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppStatCardMetrics.labelGap,
            children: [
              Flexible(child: Text(label, style: spec.labelStyle)),
              if (tooltip != null) ...[
                AppTooltip(
                  message: tooltip!,
                  child: Icon(
                    AppIcons.info,
                    size: AppStatCardMetrics.iconSize,
                    color: spec.iconColor,
                    applyTextScaling: true,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppStatCardMetrics.labelValueGap),
          Text(value, style: spec.valueStyle),
          if (description != null) Text(description!, style: spec.descriptionStyle),
        ],
      ),
    );
  }
}
