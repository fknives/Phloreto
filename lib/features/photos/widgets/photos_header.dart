import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../photos_bloc.dart';
import 'photos_sort_menu.dart';

class PhotosHeader extends StatelessWidget {
  const PhotosHeader({
    super.key,
    required this.subtitle,
    required this.sort,
    required this.onSortChanged,
    required this.onSync,
  });

  final String subtitle;
  final PhotosSort sort;
  final ValueChanged<PhotosSort> onSortChanged;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: AppPhotosMetrics.headerSpacing,
      runSpacing: AppPhotosMetrics.headerRunSpacing,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: AppPhotosMetrics.headerTitleSubtitleGap,
          children: [
            Text(context.l.photosTitle, style: context.typography.h2.copyWith(color: context.colors.text)),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
        Wrap(
          spacing: AppPhotosMetrics.headerActionSpacing,
          runSpacing: AppPhotosMetrics.headerActionRunSpacing,
          children: [
            PhotosSortMenu(sort: sort, onChanged: onSortChanged),
            AppButton(
              label: context.l.sync,
              variant: AppButtonVariant.secondary,
              icon: Symbols.sync_rounded,
              onPressed: onSync,
            ),
          ],
        ),
      ],
    );
  }
}
