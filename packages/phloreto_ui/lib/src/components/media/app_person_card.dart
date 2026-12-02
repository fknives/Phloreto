import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import '../feedback/app_tooltip.dart';
import 'app_avatar.dart';
import 'app_person_card_styles.dart';

/// A person tile: circular avatar, name and an optional pin marker.
class AppPersonCard extends StatelessWidget {
  const AppPersonCard({
    super.key,
    required this.name,
    required this.onTap,
    this.image,
    this.crop,
    this.imageSize,
    this.isPinned = false,
    this.unnamedLabel,
    this.avatarSize = AppPersonCardMetrics.avatarSize,
  });

  final String? name;
  final VoidCallback onTap;
  final ImageProvider? image;
  final Rect? crop;
  final Size? imageSize;
  final bool isPinned;

  /// Shown in place of an empty [name]. When null an unnamed card renders no text.
  final String? unnamedLabel;

  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final spec = AppPersonCardStyles.of(context).spec;
    final trimmed = name?.trim() ?? '';
    final unnamed = trimmed.isEmpty;
    final displayName = unnamed ? (unnamedLabel ?? '') : trimmed;

    return Material(
      color: Colors.transparent,
      borderRadius: AppRadii.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: spec.hoverColor,
        focusColor: spec.focusColor,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppPersonCardMetrics.paddingX,
            vertical: AppPersonCardMetrics.paddingY,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppPersonCardMetrics.avatarGap,
            children: [
              _AvatarWithPin(
                image: image,
                crop: crop,
                imageSize: imageSize,
                size: avatarSize,
                placeholder: trimmed,
                semanticLabel: displayName,
                isPinned: isPinned,
                spec: spec,
              ),
              AppTooltip(
                message: displayName.isEmpty ? trimmed : displayName,
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: unnamed ? spec.unnamedStyle : spec.nameStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarWithPin extends StatelessWidget {
  const _AvatarWithPin({
    required this.image,
    required this.crop,
    required this.imageSize,
    required this.size,
    required this.placeholder,
    required this.semanticLabel,
    required this.isPinned,
    required this.spec,
  });

  final ImageProvider? image;
  final Rect? crop;
  final Size? imageSize;
  final double size;
  final String placeholder;
  final String semanticLabel;
  final bool isPinned;
  final AppPersonCardSpec spec;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppAvatar(
          image: image,
          crop: crop,
          imageSize: imageSize,
          size: size,
          placeholder: placeholder,
          semanticLabel: semanticLabel,
        ),
        if (isPinned)
          Positioned(
            right: -AppPersonCardMetrics.pinBorderWidth,
            bottom: -AppPersonCardMetrics.pinBorderWidth,
            child: Container(
              width: AppPersonCardMetrics.pinSize,
              height: AppPersonCardMetrics.pinSize,
              decoration: BoxDecoration(
                color: spec.pinBackground,
                shape: BoxShape.circle,
                border: Border.all(color: spec.pinBorder, width: AppPersonCardMetrics.pinBorderWidth),
              ),
              child: Icon(AppIcons.pushPin, size: AppPersonCardMetrics.pinIconSize, color: spec.pinForeground),
            ),
          ),
      ],
    );
  }
}
