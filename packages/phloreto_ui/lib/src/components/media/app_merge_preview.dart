import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_avatar.dart';
import 'app_merge_preview_styles.dart';

/// Preview of a merge:
/// a target person on the left, the merge glyph pointing at it, and the sources on the right.
///
/// Sources are overlapped up to [AppMergePreviewMetrics.maxVisibleAvatars].
/// From the fourth on, the last circle shows the hidden count (`+2`).
/// Their names are comma-joined and may wrap.
class AppMergePreview extends StatelessWidget {
  const AppMergePreview({super.key, required this.target, this.sources = const []});

  final AppMergePerson target;
  final List<AppMergePerson> sources;

  @override
  Widget build(BuildContext context) {
    final spec = AppMergePreviewStyles.of(context).spec;

    if (sources.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: _PersonBlock(
          person: target,
          size: AppMergePreviewMetrics.targetAvatarSize,
          nameStyle: spec.targetNameStyle,
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: AppMergePreviewMetrics.blockGap,
      children: [
        Flexible(
          flex: 2,
          child: _PersonBlock(
            person: target,
            size: AppMergePreviewMetrics.targetAvatarSize,
            nameStyle: spec.targetNameStyle,
          ),
        ),
        _MergeGlyph(color: spec.arrowColor),
        Expanded(
          flex: 3,
          child: _Sources(sources: sources, spec: spec),
        ),
      ],
    );
  }
}

/// One person rendered by [AppMergePreview].
@immutable
class AppMergePerson {
  const AppMergePerson({required this.name, this.image, this.crop, this.imageSize});

  /// Resolved display name. The caller decides the fallback for unnamed people.
  final String name;
  final ImageProvider? image;

  /// Crop in source-image pixels, together with [imageSize].
  final Rect? crop;
  final Size? imageSize;
}

class _PersonBlock extends StatelessWidget {
  const _PersonBlock({required this.person, required this.size, required this.nameStyle});

  final AppMergePerson person;
  final double size;
  final TextStyle nameStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppMergePreviewMetrics.avatarNameGap,
      children: [
        AppAvatar(
          image: person.image,
          crop: person.crop,
          imageSize: person.imageSize,
          size: size,
          placeholder: person.name,
          semanticLabel: person.name.isEmpty ? null : person.name,
        ),
        Text(person.name, textAlign: TextAlign.center, style: nameStyle),
      ],
    );
  }
}

class _MergeGlyph extends StatelessWidget {
  const _MergeGlyph({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: 3,
      child: Icon(AppIcons.merge, size: AppMergePreviewMetrics.mergeIconSize, color: color),
    );
  }
}

class _Sources extends StatelessWidget {
  const _Sources({required this.sources, required this.spec});

  final List<AppMergePerson> sources;
  final AppMergePreviewSpec spec;

  @override
  Widget build(BuildContext context) {
    final showCount = sources.length > AppMergePreviewMetrics.maxVisibleAvatars;
    final avatars = showCount ? sources.sublist(0, AppMergePreviewMetrics.avatarsBeforeCount) : sources;
    final names = sources.map((person) => person.name).join(', ');
    final fontSize = spec.sourceNameStyle.fontSize ?? AppMergePreviewMetrics.sourceNamesFallbackFontSize;
    final namesMaxWidth =
        AppMergePreviewMetrics.sourceNamesCharacters *
        MediaQuery.textScalerOf(context).scale(fontSize) *
        AppMergePreviewMetrics.sourceNamesCharacterEm;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: AppMergePreviewMetrics.stackNamesGap,
      children: [
        _AvatarStack(avatars: avatars, hiddenCount: showCount ? sources.length - avatars.length : 0, spec: spec),
        if (names.isNotEmpty)
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: namesMaxWidth),
              child: Text(names, style: spec.sourceNameStyle),
            ),
          ),
      ],
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.avatars, required this.hiddenCount, required this.spec});

  final List<AppMergePerson> avatars;
  final int hiddenCount;
  final AppMergePreviewSpec spec;

  @override
  Widget build(BuildContext context) {
    final size = AppMergePreviewMetrics.sourceAvatarSize;
    final step = size - AppMergePreviewMetrics.sourceOverlap;
    final itemCount = avatars.length + (hiddenCount > 0 ? 1 : 0);
    final width = size + step * (itemCount - 1);

    const ring = AppMergePreviewMetrics.avatarRingWidth;

    return SizedBox(
      width: width,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var index = 0; index < avatars.length; index++)
            Positioned(
              left: index * step,
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(ring),
                decoration: BoxDecoration(color: spec.avatarRing, shape: BoxShape.circle),
                child: AppAvatar(
                  image: avatars[index].image,
                  crop: avatars[index].crop,
                  imageSize: avatars[index].imageSize,
                  size: size - ring * 2,
                  placeholder: avatars[index].name,
                  semanticLabel: avatars[index].name.isEmpty ? null : avatars[index].name,
                ),
              ),
            ),
          if (hiddenCount > 0)
            Positioned(
              left: avatars.length * step,
              child: Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(ring),
                decoration: BoxDecoration(color: spec.avatarRing, shape: BoxShape.circle),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: spec.countBackground,
                    shape: BoxShape.circle,
                    border: Border.all(color: spec.countBorder),
                  ),
                  child: Text('+$hiddenCount', style: spec.countStyle),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
