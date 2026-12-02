import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

class PhotosEmpty extends StatelessWidget {
  const PhotosEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppPhotosMetrics.emptyMaxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PhloretoMark(size: AppPhotosMetrics.emptyMarkSize),
            const SizedBox(height: AppPhotosMetrics.emptyMarkTitleGap),
            Text(
              context.l.noPhotosTitle,
              textAlign: TextAlign.center,
              style: context.typography.h2.copyWith(color: context.colors.text),
            ),
            const SizedBox(height: AppPhotosMetrics.emptyTitleMessageGap),
            Text(
              context.l.noPhotosBody,
              textAlign: TextAlign.center,
              style: context.typography.body.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
