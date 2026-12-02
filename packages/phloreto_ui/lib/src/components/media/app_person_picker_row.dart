import 'package:flutter/material.dart';

import '../../tokens/tokens.dart';
import 'app_avatar.dart';
import 'app_media_row.dart';
import 'app_person_picker_row_styles.dart';

/// A person row for pickers: optional selection glyph, avatar and name.
///
/// The row is presentation only.
/// Callers resolve the display name, the avatar crop and the tap action, [trailing] can show progress or another action.
class AppPersonPickerRow extends StatelessWidget {
  const AppPersonPickerRow({
    super.key,
    required this.name,
    this.image,
    this.crop,
    this.imageSize,
    this.selected = false,
    this.showSelection = false,
    this.enabled = true,
    this.avatarPlaceholder,
    this.trailing,
    this.onTap,
  });

  /// Resolved display name, so the package stays copy-free.
  final String name;
  final ImageProvider? image;

  /// Crop in source-image pixels, together with [imageSize].
  final Rect? crop;
  final Size? imageSize;

  final bool selected;
  final bool showSelection;
  final bool enabled;

  /// Overrides the avatar placeholder, e.g. `+` for a create row.
  final String? avatarPlaceholder;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final spec = AppPersonPickerRowStyles.of(context).spec;

    return AppMediaRow(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppMediaRowMetrics.gap,
        children: [
          if (showSelection)
            Icon(
              selected ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
              size: AppPersonPickerRowMetrics.selectionIconSize,
              color: selected ? spec.selectedIconColor : spec.unselectedIconColor,
            ),
          AppAvatar(
            image: image,
            crop: crop,
            imageSize: imageSize,
            size: AppMediaRowMetrics.avatarSize,
            placeholder: avatarPlaceholder ?? name,
            semanticLabel: name.isEmpty ? null : name,
          ),
        ],
      ),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: spec.titleStyle),
      trailing: trailing,
      highlighted: selected,
      highlightOnTrailingFocus: trailing != null,
      onTap: enabled ? onTap : null,
    );
  }
}
