import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

/// Maps a [PersonSummary] and the image resolver onto [AppPersonPickerRow].
class PersonPickerRow extends StatelessWidget {
  const PersonPickerRow({
    super.key,
    required this.person,
    required this.resolver,
    required this.onTap,
    this.selected = false,
    this.showSelection = false,
    this.enabled = true,
    this.trailing,
  });

  final PersonSummary person;
  final ImageResolver resolver;
  final VoidCallback? onTap;
  final bool selected;
  final bool showSelection;
  final bool enabled;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final avatar = person.avatar;
    return AppPersonPickerRow(
      name: person.displayName(context.l),
      image: avatar == null ? null : resolver.resolve(avatar.relativePath),
      crop: avatar == null ? null : Rect.fromLTRB(avatar.box.x1, avatar.box.y1, avatar.box.x2, avatar.box.y2),
      imageSize: avatar == null ? null : Size(avatar.imageWidth.toDouble(), avatar.imageHeight.toDouble()),
      selected: selected,
      showSelection: showSelection,
      enabled: enabled,
      trailing: trailing,
      onTap: onTap,
    );
  }
}
