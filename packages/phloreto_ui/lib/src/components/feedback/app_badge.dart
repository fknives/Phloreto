import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_badge_styles.dart';
import 'app_chip_styles.dart';

class AppBadge extends StatelessWidget {
  const AppBadge({super.key, required this.label, this.tone = AppChipTone.primary});

  final String label;
  final AppChipTone tone;

  @override
  Widget build(BuildContext context) {
    final spec = AppBadgeStyles.of(context).specFor(tone);
    final textScaler = MediaQuery.textScalerOf(context);
    final minSize = textScaler.scale(AppBadgeMetrics.minSize);

    return Container(
      constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
      padding: EdgeInsets.symmetric(horizontal: textScaler.scale(AppBadgeMetrics.paddingX)),
      decoration: BoxDecoration(color: spec.background, borderRadius: AppRadii.fullAll),
      child: Align(
        alignment: Alignment.center,
        widthFactor: 1,
        heightFactor: 1,
        child: Text(label, style: spec.labelStyle.copyWith(color: spec.foreground)),
      ),
    );
  }
}
