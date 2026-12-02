import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'viewer_image_canvas.dart';

/// The image section: image canvas, zoom and the highlighted face overlay.
///
/// Only the face under the pointer, or the row hovered/focused in the sidebar, gets a visible box.
/// Invisible hit areas over every face keep the image hoverable and clickable even while the boxes are hidden.
class ViewerImageSection extends StatelessWidget {
  const ViewerImageSection({
    super.key,
    required this.image,
    required this.faces,
    required this.highlightedFaceId,
    required this.onFaceHighlightChanged,
    required this.onFaceTap,
    required this.onDoubleTap,
    required this.resolver,
    required this.zoom,
  });

  final LibraryImage image;
  final List<FaceDetails> faces;
  final int? highlightedFaceId;
  final void Function(int faceId, bool highlighted) onFaceHighlightChanged;
  final ValueChanged<int> onFaceTap;
  final ValueChanged<Offset> onDoubleTap;
  final ImageResolver resolver;
  final TransformationController zoom;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.background,
      child: GestureDetector(
        onDoubleTapDown: (details) => onDoubleTap(details.localPosition),
        child: InteractiveViewer(
          transformationController: zoom,
          minScale: AppViewerMetrics.minZoom,
          maxScale: AppViewerMetrics.maxZoom,
          child: ViewerImageCanvas(
            imageSize: image.hasDimensions ? Size(image.width.toDouble(), image.height.toDouble()) : null,
            imageBuilder: (context, fit, cacheWidth) =>
                _StageImage(image: image, resolver: resolver, fit: fit, cacheWidth: cacheWidth),
            overlayBuilder: _overlay,
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context, ViewerImageGeometry geometry) {
    final highlightedFace = highlightedFaceId == null
        ? null
        : faces.where((face) => face.id == highlightedFaceId).firstOrNull;
    if (faces.isEmpty && highlightedFace == null) return const SizedBox.shrink();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final face in faces)
          Positioned(
            left: face.box.x1 * geometry.scale,
            top: face.box.y1 * geometry.scale,
            width: face.box.width * geometry.scale,
            height: face.box.height * geometry.scale,
            child: MouseRegion(
              key: ValueKey('viewer-face-hit-${face.id}'),
              onEnter: (_) => onFaceHighlightChanged(face.id, true),
              onExit: (_) => onFaceHighlightChanged(face.id, false),
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: <Type, GestureRecognizerFactory>{
                  _EagerTapGestureRecognizer: GestureRecognizerFactoryWithHandlers<_EagerTapGestureRecognizer>(
                    _EagerTapGestureRecognizer.new,
                    (recognizer) => recognizer.onTap = () => onFaceTap(face.id),
                  ),
                },
                child: const ColoredBox(color: Colors.transparent),
              ),
            ),
          ),
        if (highlightedFace != null)
          Positioned(
            left: highlightedFace.box.x1 * geometry.scale,
            top: highlightedFace.box.y1 * geometry.scale,
            width: highlightedFace.box.width * geometry.scale,
            height: highlightedFace.box.height * geometry.scale,
            child: IgnorePointer(
              child: AppFaceBox(
                label: highlightedFace.person?.displayName(context.l) ?? context.l.unassigned,
                tone: highlightedFace.isAssigned ? AppFaceBoxTone.primary : AppFaceBoxTone.neutral,
                highlighted: true,
              ),
            ),
          ),
      ],
    );
  }
}

/// A tap recognizer that resolves on pointer-up instead of waiting for an ancestor double-tap recognizer to release the gesture arena.
///
/// The image is wrapped in a double-click-to-toggle-zoom detector,
/// whose [DoubleTapGestureRecognizer] holds a single tap for [kDoubleTapTimeout].
/// Face hits accept eagerly so navigation is immediate.
/// A drag still wins the arena first because movement rejects this recognizer.
class _EagerTapGestureRecognizer extends TapGestureRecognizer {
  @override
  void handlePrimaryPointer(PointerEvent event) {
    super.handlePrimaryPointer(event);
    if (event is PointerUpEvent) resolve(GestureDisposition.accepted);
  }
}

class _StageImage extends StatelessWidget {
  const _StageImage({required this.image, required this.resolver, required this.fit, required this.cacheWidth});

  final LibraryImage image;
  final ImageResolver resolver;
  final BoxFit fit;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: ResizeImage.resizeIfNeeded(cacheWidth, null, resolver.resolve(image.relativePath)),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => const _ImageError(),
    );
  }
}

class _ImageError extends StatelessWidget {
  const _ImageError();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surfaceRaised,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(Symbols.broken_image_rounded, size: 24, color: context.colors.textDim),
            Text(
              context.l.couldNotLoadImage,
              textAlign: TextAlign.center,
              style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
