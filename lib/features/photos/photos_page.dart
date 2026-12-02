import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'photos_bloc.dart';
import 'widgets/photos_empty.dart';
import 'widgets/photos_header.dart';

class PhotosPage extends StatelessWidget {
  const PhotosPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PhotosBloc>(
      create: (context) => PhotosBloc(context.read())..add(const PhotosStarted()),
      child: const _PhotosView(),
    );
  }
}

class _PhotosView extends StatelessWidget {
  const _PhotosView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PhotosBloc, PhotosState>(
      builder: (context, photos) {
        final snapshot = photos.snapshot;
        if (snapshot == null) return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));

        final resolver = context.read<ImageResolver>();
        return AppImageGallery<LibraryImage>(
          images: photos.images,
          imageOf: (image) => resolver.resolve(image.relativePath),
          aspectRatioOf: (image) => image.hasDimensions ? image.aspectRatio : 1,
          semanticLabelOf: (image) => image.name,
          actionSemanticLabelOf: (image) => context.l.openImage(image.name),
          brokenLabel: context.l.couldNotPreview,
          keyOf: (image) => ValueKey(image.relativePath),
          onTap: (image) => NavigationRoutes.fromPhotosToPhoto(context, image.relativePath),
          decorator: _statusChip,
          toneOf: _toneFor,
          mutedOf: (image) => image.outcome is ImageNotProcessed,
          header: PhotosHeader(
            subtitle: _photosSubtitle(context.l, snapshot),
            sort: photos.sort,
            onSortChanged: (sort) => context.read<PhotosBloc>().add(PhotosSortChanged(sort)),
            onSync: () => NavigationRoutes.toSync(context),
          ),
          empty: const PhotosEmpty(),
          storageKey: const PageStorageKey('photos-grid'),
        );
      },
    );
  }

  static Widget _statusChip(BuildContext context, LibraryImage image) {
    final processed = image.outcome is ImageProcessed;
    return Padding(
      padding: const EdgeInsets.all(AppPhotosMetrics.tileChipInset),
      child: Align(
        alignment: processed ? Alignment.topRight : Alignment.topLeft,
        child: switch (image.outcome) {
          ImageFailed() => AppChip(label: context.l.scanError, tone: AppChipTone.danger),
          ImageNotProcessed() => AppChip(label: context.l.notProcessed),
          ImageProcessed() => AppChip(label: context.l.faceCount(image.faceCount)),
        },
      ),
    );
  }

  static AppGalleryImageTone _toneFor(LibraryImage image) {
    return switch (image.outcome) {
      ImageFailed() => AppGalleryImageTone.danger,
      ImageNotProcessed() => AppGalleryImageTone.muted,
      ImageProcessed() => AppGalleryImageTone.neutral,
    };
  }

  static String _photosSubtitle(En l, LibrarySnapshot snapshot) {
    final count = snapshot.imageCount;
    final pending = snapshot.pendingCount;
    final failed = snapshot.failedCount;
    final missing = snapshot.missingCount;
    final allProcessed = count > 0 && pending == 0 && failed == 0;
    final parts = <String>[
      l.fileCount(count),
      if (allProcessed) l.allProcessed,
      if (!allProcessed && pending > 0) l.notProcessedCount(pending),
      if (!allProcessed && failed > 0) l.scanErrorCount(failed),
      if (missing > 0) l.missingCount(missing),
    ];
    return parts.join(' · ');
  }
}
