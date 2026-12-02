import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// The viewer's face row: maps face/person data and actions into [AppMediaRow].
class ViewerFaceRow extends StatefulWidget {
  const ViewerFaceRow({
    super.key,
    required this.face,
    required this.image,
    required this.resolver,
    required this.highlighted,
    required this.onFaceHighlightChanged,
    this.onSetAvatar,
    this.onReassign,
    this.onSeePerson,
  });

  final FaceDetails face;
  final LibraryImage image;
  final ImageResolver resolver;
  final bool highlighted;
  final void Function(int faceId, bool highlighted) onFaceHighlightChanged;
  final VoidCallback? onSetAvatar;
  final VoidCallback? onReassign;
  final VoidCallback? onSeePerson;

  @override
  State<ViewerFaceRow> createState() => _ViewerFaceRowState();
}

class _ViewerFaceRowState extends State<ViewerFaceRow> {
  final MenuController _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final person = widget.face.person;
    final name = person?.displayName(context.l) ?? context.l.unassigned;
    final media = _FaceMedia.fromPerson(
      person,
      resolver: widget.resolver,
      image: widget.image,
      faceBox: widget.face.box,
    );
    final styles = AppMediaRowStyles.of(context);

    return AppMediaRow(
      leading: AppAvatar(
        image: media.image,
        crop: media.crop,
        imageSize: media.imageSize,
        size: AppMediaRowMetrics.avatarSize,
        placeholder: name,
        semanticLabel: name,
      ),
      title: AppTooltip(
        message: name,
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: styles.titleStyleFor(person == null ? AppMediaRowTone.muted : AppMediaRowTone.primary),
        ),
      ),
      trailing: person == null
          ? AppIconButton(
              icon: Symbols.add_rounded,
              tooltip: context.l.assignFaceToPersonTooltip,
              variant: AppButtonVariant.ghost,
              onPressed: widget.onReassign,
            )
          : _PersonMenu(
              controller: _menu,
              faceId: widget.face.id,
              person: person,
              onSetAvatar: widget.onSetAvatar,
              onReassign: widget.onReassign,
              onSeePerson: widget.onSeePerson,
            ),
      highlighted: widget.highlighted,
      onHighlightChanged: (highlighted) => widget.onFaceHighlightChanged(widget.face.id, highlighted),
      onTap: person == null ? null : widget.onSeePerson,
      onSecondaryTapDown: person == null ? null : (_) => _toggleMenu(),
      highlightOnTrailingFocus: true,
    );
  }

  void _toggleMenu() => _menu.isOpen ? _menu.close() : _menu.open();
}

class _FaceMedia {
  const _FaceMedia({this.image, this.crop, this.imageSize});

  factory _FaceMedia.fromPerson(
    PersonSummary? person, {
    required ImageResolver resolver,
    required LibraryImage image,
    required ImageBox faceBox,
  }) {
    final avatar = person?.avatar;
    if (avatar != null) {
      return _FaceMedia(
        image: resolver.resolve(avatar.relativePath),
        crop: Rect.fromLTRB(avatar.box.x1, avatar.box.y1, avatar.box.x2, avatar.box.y2),
        imageSize: Size(avatar.imageWidth.toDouble(), avatar.imageHeight.toDouble()),
      );
    }

    return _FaceMedia(
      image: resolver.resolve(image.relativePath),
      crop: Rect.fromLTRB(faceBox.x1, faceBox.y1, faceBox.x2, faceBox.y2),
      imageSize: image.hasDimensions ? Size(image.width.toDouble(), image.height.toDouble()) : null,
    );
  }

  final ImageProvider? image;
  final Rect? crop;
  final Size? imageSize;
}

class _PersonMenu extends StatelessWidget {
  const _PersonMenu({
    required this.person,
    required this.faceId,
    required this.controller,
    this.onSetAvatar,
    this.onReassign,
    this.onSeePerson,
  });

  final MenuController controller;
  final PersonSummary person;
  final int faceId;
  final VoidCallback? onSetAvatar;
  final VoidCallback? onReassign;
  final VoidCallback? onSeePerson;

  @override
  Widget build(BuildContext context) => AppMenuButton(
    controller: controller,
    tooltip: context.l.faceActionsTooltip,
    items: [
      AppMenuItem(
        label: context.l.setAsAvatar,
        icon: Symbols.account_circle_rounded,
        enabled: person.avatar?.faceId != faceId,
        onSelected: () => onSetAvatar?.call(),
      ),
      AppMenuItem(
        label: context.l.reassignFace,
        icon: Symbols.swap_horiz_rounded,
        onSelected: () => onReassign?.call(),
      ),
      AppMenuItem(
        label: context.l.seePersonImages,
        icon: Symbols.photo_library_rounded,
        onSelected: () => onSeePerson?.call(),
      ),
    ],
  );
}
