import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// The image canvas: one stack containing the image and an optional overlay.
///
/// The source dimensions select contained vs. fitted presentation.
class ViewerImageCanvas extends StatelessWidget {
  const ViewerImageCanvas({super.key, required this.imageSize, required this.imageBuilder, this.overlayBuilder});

  final Size? imageSize;
  final ViewerImageBuilder imageBuilder;
  final ViewerOverlayBuilder? overlayBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = AppViewerMetrics.stagePadding;
        final available = Size(
          math.max(0, constraints.maxWidth - padding * 2),
          math.max(0, constraints.maxHeight - padding * 2),
        );
        final source = imageSize;
        if (source == null || available.isEmpty) {
          return Padding(
            padding: EdgeInsets.all(padding),
            child: Stack(
              fit: StackFit.expand,
              children: [imageBuilder(context, BoxFit.contain, _cacheWidth(context, available.width))],
            ),
          );
        }

        final fitted = _contain(source, available);
        final geometry = ViewerImageGeometry(imageSize: source, fittedSize: fitted);
        final cacheWidth = math.min(source.width, 4096).toInt();

        return Center(
          child: SizedBox(
            width: fitted.width,
            height: fitted.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: [BoxShadow(color: context.colors.shadow, blurRadius: 40, offset: const Offset(0, 18))],
                    ),
                    child: imageBuilder(context, BoxFit.fill, cacheWidth),
                  ),
                ),
                if (overlayBuilder != null) Positioned.fill(child: overlayBuilder!(context, geometry)),
              ],
            ),
          ),
        );
      },
    );
  }

  static Size _contain(Size image, Size available) {
    final scale = math.min(available.width / image.width, available.height / image.height);
    return Size(image.width * scale, image.height * scale);
  }

  static int _cacheWidth(BuildContext context, double width) {
    final physical = width * MediaQuery.devicePixelRatioOf(context);
    if (!physical.isFinite || physical <= 0) return 256;
    const bucket = AppViewerMetrics.imageCacheBucket;
    return ((physical / bucket).ceil() * bucket).clamp(256, 4096).toInt();
  }
}

typedef ViewerImageBuilder = Widget Function(BuildContext context, BoxFit fit, int cacheWidth);
typedef ViewerOverlayBuilder = Widget Function(BuildContext context, ViewerImageGeometry geometry);

/// Static image geometry in the rendered stage.
class ViewerImageGeometry {
  const ViewerImageGeometry({required this.imageSize, required this.fittedSize});

  final Size imageSize;
  final Size fittedSize;

  double get scale => fittedSize.width / imageSize.width;
}
