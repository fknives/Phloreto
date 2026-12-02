import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/app_metrics.dart';
import 'app_avatar_styles.dart';

/// A circular avatar image, optionally cropped to a face box.
///
/// Pass [crop] in source-image pixels together with [imageSize] to zoom the image to that box.
/// Without a crop the image is shown cover-fit.
/// When [image] is null a placeholder shows the first letter of [placeholder] (or `?`).
/// Set [empty] to render only the avatar chrome, without an image or placeholder.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.image,
    this.crop,
    this.imageSize,
    this.size = 56,
    this.placeholder,
    this.semanticLabel,
    this.empty = false,
  });

  final ImageProvider? image;
  final Rect? crop;
  final Size? imageSize;
  final double size;
  final String? placeholder;
  final String? semanticLabel;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final spec = AppAvatarStyles.of(context).spec;
    final image = this.image;
    final crop = this.crop;
    final imageSize = this.imageSize;
    final canCrop = image != null && crop != null && imageSize != null && imageSize.width > 0 && imageSize.height > 0;

    final Widget? child;
    if (empty) {
      child = null;
    } else if (image == null) {
      child = _AvatarPlaceholder(label: placeholder, style: spec.placeholderStyle);
    } else if (canCrop) {
      child = _AvatarCrop(
        image: image,
        crop: crop,
        imageSize: imageSize,
        size: size,
        placeholder: placeholder,
        placeholderStyle: spec.placeholderStyle,
      );
    } else {
      child = Image(
        image: image,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      );
    }

    final content = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(shape: BoxShape.circle, color: spec.background),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: spec.border),
      ),
      child: child,
    );

    if (empty) return ExcludeSemantics(child: content);
    return Semantics(image: true, label: semanticLabel, child: content);
  }
}

class _AvatarCrop extends StatelessWidget {
  const _AvatarCrop({
    required this.image,
    required this.crop,
    required this.imageSize,
    required this.size,
    required this.placeholderStyle,
    this.placeholder,
  });

  final ImageProvider image;
  final Rect crop;
  final Size imageSize;
  final double size;
  final TextStyle placeholderStyle;
  final String? placeholder;

  @override
  Widget build(BuildContext context) {
    final side = math.max(crop.width, crop.height);
    final scale = side <= 0 ? 1.0 : size / side;
    final width = imageSize.width * scale;
    final height = imageSize.height * scale;
    final center = crop.center;
    final cacheWidth = math.min(imageSize.width.ceil(), AppAvatarMetrics.maxCacheWidth);

    return SizedBox.square(
      dimension: size,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: width,
          maxHeight: height,
          alignment: Alignment.topLeft,
          child: Transform.translate(
            offset: Offset(size / 2 - center.dx * scale, size / 2 - center.dy * scale),
            child: SizedBox(
              width: width,
              height: height,
              child: Image(
                image: ResizeImage.resizeIfNeeded(cacheWidth, null, image),
                fit: BoxFit.fill,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) =>
                    _AvatarPlaceholder(label: placeholder, style: placeholderStyle),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder({required this.style, this.label});

  final TextStyle style;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label?.trim() ?? '';
    final initial = text.isEmpty ? '?' : text.substring(0, 1).toUpperCase();

    return Center(child: Text(initial, style: style));
  }
}
