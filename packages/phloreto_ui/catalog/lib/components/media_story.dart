import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import '../fixtures/fixtures.dart';
import '../story_frame.dart';

Widget mediaStory(BuildContext context) {
  const resolver = MockImageResolver();
  const crop = Rect.fromLTWH(10, 10, 80, 80);
  const source = Size(100, 100);

  final size = context.knobs.double.slider(
    label: 'Size',
    initialValue: 56,
    min: 32,
    max: 96,
    divisions: 8,
    precision: 0,
  );
  final name = context.knobs.string(label: 'Name', initialValue: 'Alice');
  final showImage = context.knobs.boolean(label: 'Show avatar image', initialValue: true);
  final pinned = context.knobs.boolean(label: 'Pinned', initialValue: true);

  final image = resolver.resolve(mockFace3);

  return StoryFrame(
    maxWidth: 960,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Media', style: context.typography.h2.copyWith(color: context.colors.text)),
        const SizedBox(height: 4),
        Text(
          'Circular avatars and person cards. Captions under each example describe the state.',
          style: context.typography.body.copyWith(color: context.colors.textMuted),
        ),
        const SizedBox(height: 24),

        _heading(context, 'Playground'),
        Text(
          'Knobs drive the card below. Toggle the image to see the placeholder fallback.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 24,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _labeled(
              context,
              'person card',
              AppPersonCard(
                name: name.isEmpty ? null : name,
                unnamedLabel: 'Unnamed',
                isPinned: pinned,
                avatarSize: size,
                image: showImage ? image : null,
                crop: showImage ? crop : null,
                imageSize: showImage ? source : null,
                onTap: () {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        _heading(context, 'Avatars'),
        Text(
          'Fallback initial, cover-fit image, and a face crop (image path + box + source size).',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 24,
          runSpacing: 24,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _labeled(context, 'no image → ?', const AppAvatar()),
            _labeled(context, 'no image → initial', const AppAvatar(placeholder: 'Alice')),
            _labeled(context, 'image, cover-fit', AppAvatar(image: resolver.resolve(mockFace2))),
            _labeled(
              context,
              'image + face crop',
              AppAvatar(image: resolver.resolve(mockFace1), crop: crop, imageSize: source),
            ),
            _labeled(context, 'large 96', AppAvatar(size: 96, placeholder: 'A')),
          ],
        ),
        const SizedBox(height: 32),

        _heading(context, 'Person cards'),
        Text(
          'Named, pinned, unnamed, and a long name that truncates. The avatar is the same widget as above.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _labeled(
              context,
              'pinned',
              AppPersonCard(
                name: 'Alice',
                isPinned: true,
                image: resolver.resolve(mockFace3),
                crop: crop,
                imageSize: source,
                onTap: () {},
              ),
            ),
            _labeled(
              context,
              'named',
              AppPersonCard(
                name: 'Bob',
                image: resolver.resolve(mockFace2),
                crop: crop,
                imageSize: source,
                onTap: () {},
              ),
            ),
            _labeled(context, 'unnamed', AppPersonCard(name: null, unnamedLabel: 'Unnamed', onTap: () {})),
            _labeled(context, 'long name', AppPersonCard(name: 'Alexandria Montgomery', onTap: () {})),
          ],
        ),
        const SizedBox(height: 32),

        _heading(context, 'Media rows'),
        Text(
          'One layout with leading/title/trailing slots. Face rows use the dots menu; person rows use any trailing action.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 360,
          child: Column(
            children: [
              _FaceRowSample(name: 'Alice', image: resolver.resolve(mockFace3)),
              _FaceRowSample(name: 'Bob', image: resolver.resolve(mockFace2), highlighted: true),
              _MediaRowSample(
                name: 'Unassigned',
                image: resolver.resolve(mockFace1),
                muted: true,
                trailing: AppIconButton(
                  icon: Symbols.add_rounded,
                  tooltip: 'Create a person from this face',
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),

        _heading(context, 'Person rows'),
        Text(
          'The same row with a person avatar and a caller-supplied trailing slot.',
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: 360,
          child: Column(
            children: [
              _MediaRowSample(
                name: 'Alice',
                image: resolver.resolve(mockFace3),
                trailing: const Icon(Icons.check, size: 18),
              ),
              _MediaRowSample(
                name: 'Bob',
                image: resolver.resolve(mockFace2),
                trailing: const Icon(Icons.chevron_right, size: 18),
              ),
              const _MediaRowSample(name: 'Unnamed', muted: true, trailing: Icon(Icons.add, size: 18)),
            ],
          ),
        ),
      ],
    ),
  );
}

const _rowCrop = Rect.fromLTWH(10, 10, 80, 80);
const _rowSource = Size(100, 100);

List<AppMenuItem> _faceMenuItems() {
  return [
    AppMenuItem(label: 'Set as avatar', icon: Symbols.account_circle_rounded, onSelected: () {}),
    AppMenuItem(label: 'Reassign face…', icon: Symbols.swap_horiz_rounded, onSelected: () {}),
    AppMenuItem(label: 'See person images', icon: Symbols.photo_library_rounded, onSelected: () {}),
  ];
}

class _FaceRowSample extends StatefulWidget {
  const _FaceRowSample({required this.name, required this.image, this.highlighted = false});

  final String name;
  final ImageProvider image;
  final bool highlighted;

  @override
  State<_FaceRowSample> createState() => _FaceRowSampleState();
}

class _FaceRowSampleState extends State<_FaceRowSample> {
  final MenuController _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final styles = AppMediaRowStyles.of(context);

    return AppMediaRow(
      leading: AppAvatar(
        image: widget.image,
        crop: _rowCrop,
        imageSize: _rowSource,
        size: AppMediaRowMetrics.avatarSize,
        placeholder: widget.name,
        semanticLabel: widget.name,
      ),
      title: AppTooltip(
        message: widget.name,
        child: Text(widget.name, style: styles.titleStyle),
      ),
      trailing: AppMenuButton(controller: _menu, tooltip: 'Face actions', items: _faceMenuItems()),
      highlighted: widget.highlighted,
      onTap: () {},
      onSecondaryTapDown: (_) => _menu.isOpen ? _menu.close() : _menu.open(),
    );
  }
}

class _MediaRowSample extends StatelessWidget {
  const _MediaRowSample({required this.name, this.image, this.trailing, this.muted = false});

  final String name;
  final ImageProvider? image;
  final Widget? trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final styles = AppMediaRowStyles.of(context);

    return AppMediaRow(
      leading: AppAvatar(
        image: image,
        crop: image == null ? null : _rowCrop,
        imageSize: image == null ? null : _rowSource,
        size: AppMediaRowMetrics.avatarSize,
        placeholder: name,
        semanticLabel: name,
      ),
      title: AppTooltip(
        message: name,
        child: Text(name, style: styles.titleStyleFor(muted ? AppMediaRowTone.muted : AppMediaRowTone.primary)),
      ),
      trailing: trailing,
      onTap: () {},
    );
  }
}

Widget _heading(BuildContext context, String text) {
  return Text(text, style: context.typography.h3.copyWith(color: context.colors.text));
}

Widget _labeled(BuildContext context, String label, Widget child) {
  return SizedBox(
    width: 140,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: context.typography.caps.copyWith(color: context.colors.textDim),
          ),
        ),
        child,
      ],
    ),
  );
}
