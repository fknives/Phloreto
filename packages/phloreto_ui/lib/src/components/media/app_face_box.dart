import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_face_box_styles.dart';

/// A face rectangle drawn over the image stage.
///
/// [tone] selects the primary or neutral style; [highlighted] adds the wash.
/// Hover/linking is owned by the stage hit areas, so the box is purely visual.
class AppFaceBox extends StatelessWidget {
  const AppFaceBox({super.key, required this.label, required this.tone, this.highlighted = false});

  final String label;
  final AppFaceBoxTone tone;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final spec = AppFaceBoxStyles.of(context).specFor(tone);

    return Semantics(
      container: true,
      label: label,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: AppMotion.fast,
              decoration: BoxDecoration(
                color: highlighted ? spec.highlight : Colors.transparent,
                borderRadius: AppFaceBoxMetrics.radiusAll,
                border: Border.all(color: spec.border, width: AppFaceBoxMetrics.borderWidth),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: -AppFaceBoxMetrics.labelOffset,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppFaceBoxMetrics.labelPaddingX,
                vertical: AppFaceBoxMetrics.labelPaddingY,
              ),
              decoration: BoxDecoration(color: spec.labelBackground, borderRadius: AppFaceBoxMetrics.labelRadiusAll),
              child: Text(label, maxLines: 1, style: spec.labelStyle.copyWith(color: spec.labelForeground)),
            ),
          ),
        ],
      ),
    );
  }
}
