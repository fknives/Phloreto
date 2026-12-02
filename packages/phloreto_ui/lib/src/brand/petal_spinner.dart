import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Three brand petals orbiting a stationary centre petal.
///
/// The shape follows the logo: round coral lobes with a soft offset highlight.
///
/// Choose the constructor by surface:
///
/// * `PetalSpinner()`: brand colours (coral + gold) on neutral surfaces.
/// * `PetalSpinner.tint(color: …)`: explicit monochrome for custom surfaces.
/// * `PetalSpinner.inherit()`: monochrome using the ambient [IconTheme] colour,
///                             falling back to [DefaultTextStyle] and then the theme text colour.
///
/// The size is clamped to at least one logical pixel.
/// Pass [semanticLabel] to describe the work to screen readers.
///
/// When reduced motion is enabled the orbit does not animate.
/// Surrounding text should still communicate that work is in progress!
///
/// The spinner already includes a [RepaintBoundary].
class PetalSpinner extends StatefulWidget {
  const PetalSpinner.tint({
    super.key,
    double size = 18,
    this.semanticLabel,
    this.scaleWithText = false,
    required Color this.color,
  }) : size = size < 1 ? 1 : size,
       inheritColor = false;

  const PetalSpinner({super.key, double size = 18, this.semanticLabel, this.scaleWithText = false})
    : size = size < 1 ? 1 : size,
      color = null,
      inheritColor = false;

  const PetalSpinner.inherit({super.key, double size = 18, this.semanticLabel, this.scaleWithText = false})
    : size = size < 1 ? 1 : size,
      color = null,
      inheritColor = true;

  final double size;
  final Color? color;
  final bool inheritColor;

  /// Accessibility label. When null the spinner adds no semantics node.
  final String? semanticLabel;

  /// Whether [size] follows the ambient text scale.
  ///
  /// Use this for spinners placed inline with text. Leave it false for standalone page-loading spinners.
  final bool scaleWithText;

  @override
  State<PetalSpinner> createState() => _PetalSpinnerState();
}

class _PetalSpinnerState extends State<PetalSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.3;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final monochromeColor = widget.inheritColor
        ? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? colors.text
        : widget.color;
    final size = widget.scaleWithText
        ? math.max(1.0, MediaQuery.textScalerOf(context).scale(widget.size))
        : widget.size;
    final spinner = RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _PetalSpinnerPainter(
          animation: _controller,
          color: monochromeColor ?? colors.primary,
          goldColor: colors.warning,
          monochrome: monochromeColor != null,
        ),
      ),
    );

    final label = widget.semanticLabel;
    if (label == null) return spinner;
    return Semantics(label: label, child: spinner);
  }
}

class _PetalSpinnerPainter extends CustomPainter {
  _PetalSpinnerPainter({
    required this.animation,
    required this.color,
    required this.goldColor,
    required this.monochrome,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final Color goldColor;
  final bool monochrome;

  static const _opacities = [1.0, 0.88, 0.76];

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final center = size.center(Offset.zero);
    final orbit = side * 0.24;
    final petalRadius = side * 0.17;
    final centerRadius = side * 0.12;
    final rotationRadians = animation.value * 2 * math.pi;
    final petalStepRadians = 2 * math.pi / _opacities.length;
    final highlight = Paint()..color = Colors.white.withValues(alpha: 0.26);

    for (var index = 0; index < _opacities.length; index++) {
      final opacity = _opacities[index];
      final paint = Paint()..color = color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rotationRadians + index * petalStepRadians);
      canvas.translate(orbit, 0);

      canvas.drawCircle(Offset.zero, petalRadius, paint);
      if (!monochrome) {
        canvas.drawCircle(
          Offset(-petalRadius * 0.18, -petalRadius * 0.18),
          petalRadius * 0.55,
          Paint()..color = highlight.color.withValues(alpha: highlight.color.a * opacity),
        );
      }

      canvas.restore();
    }

    final centerPetal = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center, radius: centerRadius))
      ..addOval(Rect.fromCircle(center: center, radius: centerRadius * 0.34));
    canvas.drawPath(centerPetal, Paint()..color = color);
    if (!monochrome) {
      canvas.drawCircle(center + Offset(-centerRadius * 0.18, -centerRadius * 0.18), centerRadius * 0.55, highlight);
      canvas.drawCircle(center, centerRadius * 0.34, Paint()..color = goldColor);
    }
  }

  @override
  bool shouldRepaint(covariant _PetalSpinnerPainter oldDelegate) {
    return oldDelegate.animation != animation ||
        oldDelegate.color != color ||
        oldDelegate.goldColor != goldColor ||
        oldDelegate.monochrome != monochrome;
  }
}
