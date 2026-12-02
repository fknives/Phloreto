import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_gallery_styles.dart';

/// One interactive image tile used by [AppImageGallery].
class AppGalleryTile extends StatefulWidget {
  const AppGalleryTile({
    super.key,
    required this.image,
    required this.height,
    required this.cacheWidth,
    this.semanticLabel,
    this.actionSemanticLabel,
    this.brokenLabel,
    this.tone = AppGalleryImageTone.neutral,
    this.muted = false,
    this.decorator,
    this.onTap,
  });

  final ImageProvider image;
  final double height;
  final int cacheWidth;
  final String? semanticLabel;

  /// Accessibility label used instead of [semanticLabel] when [onTap] is set, for example "Open photo".
  /// Defaults to [semanticLabel].
  final String? actionSemanticLabel;

  /// Text shown when the image cannot be decoded. When null only the icon shows.
  final String? brokenLabel;

  final AppGalleryImageTone tone;
  final bool muted;
  final Widget? decorator;
  final VoidCallback? onTap;

  @override
  State<AppGalleryTile> createState() => _AppGalleryTileState();
}

class _AppGalleryTileState extends State<AppGalleryTile> {
  final WidgetStatesController _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semanticLabel = widget.onTap == null
        ? widget.semanticLabel
        : (widget.actionSemanticLabel ?? widget.semanticLabel);
    final styles = AppGalleryStyles.of(context).spec;

    return Semantics(
      button: widget.onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: widget.height,
        child: ListenableBuilder(
          listenable: _states,
          builder: (context, _) {
            return Material(
              color: styles.tileBackground,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadii.mdAll,
                side: styles.borderFor(widget.tone).resolve(_states.value) ?? BorderSide.none,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _GalleryImage(
                    image: widget.image,
                    cacheWidth: widget.cacheWidth,
                    muted: widget.muted,
                    brokenLabel: widget.brokenLabel,
                  ),
                  if (widget.onTap != null)
                    Positioned.fill(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          statesController: _states,
                          onTap: widget.onTap,
                          overlayColor: styles.overlayColor,
                        ),
                      ),
                    ),
                  if (widget.decorator != null) Positioned.fill(child: IgnorePointer(child: widget.decorator)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GalleryImage extends StatelessWidget {
  const _GalleryImage({required this.image, required this.cacheWidth, required this.muted, required this.brokenLabel});

  final ImageProvider image;
  final int cacheWidth;
  final bool muted;
  final String? brokenLabel;

  @override
  Widget build(BuildContext context) {
    final styles = AppGalleryStyles.of(context).spec;
    final picture = Image(
      image: ResizeImage.resizeIfNeeded(cacheWidth, null, image),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => ColoredBox(
        color: styles.tileBackground,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppGalleryMetrics.brokenGap,
            children: [
              Icon(AppIcons.brokenImage, size: AppGalleryMetrics.brokenIconSize, color: styles.brokenIconColor),
              if (brokenLabel != null) Text(brokenLabel!, style: styles.brokenLabelStyle),
            ],
          ),
        ),
      ),
    );

    return muted ? Opacity(opacity: AppGalleryMetrics.mutedOpacity, child: picture) : picture;
  }
}
