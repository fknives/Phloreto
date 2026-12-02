import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// The face header on reassign/new-person screens.
class FaceSummary extends StatelessWidget {
  const FaceSummary({super.key, required this.face, required this.image, required this.resolver, this.onNewPerson});

  final FaceDetails face;
  final LibraryImage image;
  final ImageResolver resolver;
  final VoidCallback? onNewPerson;

  @override
  Widget build(BuildContext context) {
    final name = face.person?.displayName(context.l) ?? context.l.unassignedFace;
    final hasDimensions = image.width > 0 && image.height > 0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 12,
      children: [
        AppAvatar(
          image: resolver.resolve(image.relativePath),
          crop: Rect.fromLTRB(face.box.x1, face.box.y1, face.box.x2, face.box.y2),
          imageSize: hasDimensions ? Size(image.width.toDouble(), image.height.toDouble()) : null,
          size: AppSizes.avatarMd,
          placeholder: name,
          semanticLabel: name,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                name,
                style: context.typography.body.copyWith(color: context.colors.text, fontWeight: FontWeight.w600),
              ),
              Text(
                context.l.fromImage(image.name),
                style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
