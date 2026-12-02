import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'viewer_face_row.dart';

/// Metadata, reveal and face actions for the viewer.
class ViewerSidebar extends StatelessWidget {
  const ViewerSidebar({
    super.key,
    required this.image,
    required this.faces,
    this.facesLoading = false,
    required this.facesFailure,
    required this.highlightedFaceId,
    required this.onFaceHighlightChanged,
    required this.resolver,
    required this.onSetAvatar,
    required this.onReassign,
    required this.onSeePerson,
    required this.onReveal,
  });

  final LibraryImage image;
  final List<FaceDetails> faces;
  final bool facesLoading;
  final AppFailure? facesFailure;
  final int? highlightedFaceId;
  final void Function(int faceId, bool highlighted) onFaceHighlightChanged;
  final ImageResolver resolver;
  final ValueChanged<int> onSetAvatar;
  final ValueChanged<int> onReassign;
  final ValueChanged<int> onSeePerson;
  final Future<void> Function(String relativePath) onReveal;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(left: BorderSide(color: context.colors.border)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppViewerMetrics.sidebarPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Metadata(image: image),
            SizedBox(height: AppViewerMetrics.sidebarSectionGap),
            AppButton(
              label: context.l.revealInFileManager,
              icon: Symbols.folder_open_rounded,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.sm,
              expanded: true,
              onPressed: () => unawaited(onReveal(image.relativePath)),
            ),
            SizedBox(height: AppViewerMetrics.sidebarSectionGap),
            Divider(color: context.colors.border),
            SizedBox(height: AppViewerMetrics.sidebarSectionGap),
            _FacesHeader(count: faces.length),
            AppInlineMessage(
              visible: facesFailure != null,
              childPadding: EdgeInsetsGeometry.only(top: AppViewerMetrics.sidebarSectionGap),
              message: facesFailure?.message(context.l) ?? '',
              tone: AppInlineMessageTone.danger,
              showIcon: true,
            ),
            SizedBox(height: AppViewerMetrics.sidebarSectionGap),
            if (facesLoading && faces.isEmpty)
              Row(
                spacing: 8,
                children: [
                  PetalSpinner(size: 16, semanticLabel: context.l.loadingFaces, scaleWithText: true),
                  Flexible(
                    child: Text(
                      context.l.loadingFacesMessage,
                      style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
                    ),
                  ),
                ],
              )
            else if (faces.isEmpty)
              Text(context.l.noFacesInImage, style: context.typography.bodySm.copyWith(color: context.colors.textMuted))
            else
              Column(
                spacing: AppViewerMetrics.faceListGap,
                children: [
                  for (final face in faces)
                    ViewerFaceRow(
                      key: ValueKey(face.id),
                      face: face,
                      image: image,
                      resolver: resolver,
                      highlighted: face.id == highlightedFaceId,
                      onFaceHighlightChanged: onFaceHighlightChanged,
                      onSetAvatar: face.isAssigned ? () => onSetAvatar(face.id) : null,
                      onReassign: () => onReassign(face.id),
                      onSeePerson: face.isAssigned ? () => onSeePerson(face.person!.id) : null,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.image});

  final LibraryImage image;

  @override
  Widget build(BuildContext context) {
    final resolution = image.hasDimensions ? '${image.width} × ${image.height}' : context.l.unknown;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppViewerMetrics.metadataRowGap,
      children: [
        _MetadataRow(label: context.l.modifiedLabel, value: _formatModified(image.mtimeMs)),
        _MetadataRow(label: context.l.sizeLabel, value: _formatBytes(context.l, image.sizeBytes)),
        _MetadataRow(label: context.l.resolutionLabel, value: resolution),
        _MetadataRow(label: context.l.pathLabel, value: image.relativePath, selectable: true),
      ],
    );
  }

  static String _formatModified(int mtimeMs) {
    final value = DateTime.fromMillisecondsSinceEpoch(mtimeMs);
    String two(int value) => value.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}';
  }

  static String _formatBytes(En l, int bytes) {
    if (bytes < 1024) return '$bytes ${l.bytesUnit}';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} ${l.kilobytesUnit}';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} ${l.megabytesUnit}';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(gb < 10 ? 1 : 0)} ${l.gigabytesUnit}';
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value, this.selectable = false});

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final valueStyle = context.typography.body.copyWith(color: context.colors.text);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppViewerMetrics.metadataValueGap,
      children: [
        Text(label, style: context.typography.body.copyWith(color: context.colors.textMuted)),
        Expanded(
          child: selectable
              ? SelectableText(value, textAlign: TextAlign.right, style: valueStyle)
              : Text(value, textAlign: TextAlign.right, style: valueStyle),
        ),
      ],
    );
  }
}

class _FacesHeader extends StatelessWidget {
  const _FacesHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppViewerMetrics.sectionTitleGap,
      children: [
        Text(context.l.facesTitle, style: context.typography.caps.copyWith(color: context.colors.textMuted)),
        AppBadge(label: '$count'),
      ],
    );
  }
}
