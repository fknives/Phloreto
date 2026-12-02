import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Large face preview used on the new-person screen.
class FacePreviewCard extends StatelessWidget {
  const FacePreviewCard({super.key, required this.face, required this.image, required this.resolver});

  final FaceDetails face;
  final LibraryImage image;
  final ImageResolver resolver;

  @override
  Widget build(BuildContext context) {
    final hasDimensions = image.width > 0 && image.height > 0;
    return AppPanel(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          AppAvatar(
            image: resolver.resolve(image.relativePath),
            crop: Rect.fromLTRB(face.box.x1, face.box.y1, face.box.x2, face.box.y2),
            imageSize: hasDimensions ? Size(image.width.toDouble(), image.height.toDouble()) : null,
            size: AppSizes.avatarXl,
            placeholder: context.l.facePlaceholder,
            semanticLabel: context.l.faceFromImage(image.name),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.avatarXl),
            child: Text(
              context.l.fromImage(image.name),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
