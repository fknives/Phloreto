import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../theme/theme.dart';
import '../../tokens/tokens.dart';
import 'app_gallery_styles.dart';
import 'app_gallery_tile.dart';

/// Responsive masonry gallery for any image-like item.
///
/// The caller supplies the image provider, aspect ratio and tap action.
/// Optional callbacks add a per-tile decorator (chips/tags),
/// a border tone and image dimming without rebuilding the grid itself.
class AppImageGallery<T> extends StatelessWidget {
  const AppImageGallery({
    super.key,
    required this.images,
    required this.imageOf,
    required this.aspectRatioOf,
    this.onTap,
    this.semanticLabelOf,
    this.actionSemanticLabelOf,
    this.keyOf,
    this.decorator,
    this.toneOf,
    this.mutedOf,
    this.header,
    this.empty,
    this.brokenLabel,
    this.storageKey,
    this.contentTopPadding,
  });

  final List<T> images;
  final ImageProvider Function(T image) imageOf;
  final double Function(T image) aspectRatioOf;
  final ValueChanged<T>? onTap;
  final String Function(T image)? semanticLabelOf;

  /// Accessibility label used when the tile is tappable, for example "Open photo".
  /// Defaults to [semanticLabelOf].
  final String Function(T image)? actionSemanticLabelOf;

  final Key Function(T image)? keyOf;
  final Widget? Function(BuildContext context, T image)? decorator;
  final AppGalleryImageTone Function(T image)? toneOf;
  final bool Function(T image)? mutedOf;

  /// Optional page header, laid out with the gallery's page padding.
  final Widget? header;

  /// Shown when [images] is empty.
  final Widget? empty;

  /// Text shown on tiles whose image cannot be decoded.
  final String? brokenLabel;

  final Key? storageKey;

  /// Top spacing used when there is no [header]. Defaults to the page padding.
  final double? contentTopPadding;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final horizontal = layout.pagePadding;
    final crossAxisCount = layout.photoColumns;
    final crossAxisGap = layout.gridGap;
    final top = header == null ? (contentTopPadding ?? horizontal) : 0.0;
    final bottom = horizontal;

    return CustomScrollView(
      key: storageKey,
      slivers: [
        if (header != null)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(horizontal, horizontal, horizontal, AppGalleryMetrics.headerBottomGap),
            sliver: SliverToBoxAdapter(child: header),
          ),
        if (images.isEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom),
            sliver: SliverFillRemaining(hasScrollBody: false, child: empty ?? const SizedBox.shrink()),
          )
        else
          SliverLayoutBuilder(
            builder: (context, constraints) {
              final available = (constraints.crossAxisExtent - horizontal * 2).clamp(0.0, double.infinity);
              final cellWidth = (available - crossAxisGap * (crossAxisCount - 1)) / crossAxisCount;
              final cacheWidth = AppGalleryMetrics.cacheWidth(cellWidth, MediaQuery.devicePixelRatioOf(context));
              final viewportHeight = constraints.viewportMainAxisExtent;

              return SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom),
                sliver: SliverMasonryGrid.count(
                  crossAxisCount: crossAxisCount,
                  mainAxisSpacing: crossAxisGap,
                  crossAxisSpacing: crossAxisGap,
                  childCount: images.length,
                  itemBuilder: (context, index) {
                    final item = images[index];
                    return AppGalleryTile(
                      key: keyOf?.call(item),
                      image: imageOf(item),
                      height: AppGalleryMetrics.tileHeight(
                        cellWidth: cellWidth,
                        aspectRatio: aspectRatioOf(item),
                        compact: context.isCompact,
                        viewportHeight: viewportHeight,
                      ),
                      cacheWidth: cacheWidth,
                      semanticLabel: semanticLabelOf?.call(item),
                      actionSemanticLabel: actionSemanticLabelOf?.call(item),
                      brokenLabel: brokenLabel,
                      tone: toneOf?.call(item) ?? AppGalleryImageTone.neutral,
                      muted: mutedOf?.call(item) ?? false,
                      decorator: decorator?.call(context, item),
                      onTap: onTap == null ? null : () => onTap!(item),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
