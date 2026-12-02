import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_chip_styles.dart';

class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, this.icon, this.tone = AppChipTone.neutral});

  final String label;
  final IconData? icon;
  final AppChipTone tone;

  @override
  Widget build(BuildContext context) {
    final spec = AppChipStyles.of(context).specFor(tone);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppChipMetrics.paddingX, vertical: AppChipMetrics.paddingY),
      decoration: BoxDecoration(
        color: spec.background,
        borderRadius: AppRadii.xsAll,
        border: Border.all(color: spec.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: AppChipMetrics.iconGap,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppChipMetrics.iconSize, applyTextScaling: true, color: spec.iconColor),
          ],
          Text(label, style: spec.labelStyle.copyWith(color: spec.foreground)),
        ],
      ),
    );
  }
}
