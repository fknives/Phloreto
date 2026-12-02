import 'package:flutter/material.dart';

import '../../theme/theme.dart';

class AppMeter extends StatelessWidget {
  const AppMeter({super.key, required this.value, this.color, this.height = 6, this.trackColor});

  final double value;
  final Color? color;
  final double height;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: trackColor ?? context.colors.border,
        valueColor: AlwaysStoppedAnimation(color ?? context.colors.primary),
      ),
    );
  }
}
