import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../person_bloc.dart';
import 'person_name_input.dart';

typedef _PersonTitleData = ({PersonSummary? person, bool loading, bool renaming, bool pinning, String subtitle});

/// Title bar for one person: avatar, always-editable name, image count and merge entry.
class PersonTitleBar extends StatefulWidget {
  const PersonTitleBar({super.key, this.onBack, this.onMerge, this.onEditingEnded});

  final VoidCallback? onBack;
  final VoidCallback? onMerge;

  /// Called after the name field explicitly ends editing,
  /// so the page can restore its own keyboard shortcuts (Escape to close).
  final VoidCallback? onEditingEnded;

  @override
  State<PersonTitleBar> createState() => _PersonTitleBarState();
}

class _PersonTitleBarState extends State<PersonTitleBar> {
  final PersonNameInputController _nameInput = PersonNameInputController();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<PersonBloc, PersonState, _PersonTitleData>(
      selector: (state) {
        final person = state.person;
        return (
          person: person,
          loading: state.loading,
          renaming: state.renaming,
          pinning: state.pinning,
          subtitle: person == null ? '' : _subtitle(context.l, person, state),
        );
      },
      builder: (context, data) {
        final person = data.person;
        if (person == null && !data.loading) {
          return AppTitleBar(title: context.l.personTitle, onBack: widget.onBack, backTooltip: context.l.back);
        }

        final resolver = context.read<ImageResolver>();
        return AppTitleBar(
          title: person?.displayName(context.l) ?? context.l.personTitle,
          onBack: widget.onBack == null ? null : _back,
          backTooltip: context.l.back,
          centerContent: false,
          leading: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppPersonMetrics.titleBarPaddingY),
            child: _avatar(context.l, person, resolver, AppPersonMetrics.titleAvatarSize),
          ),
          titleWidget: _buildTitle(context, person, data.subtitle, data.renaming),
          actions: [
            _PinAction(
              person: person,
              pinning: data.pinning,
              onPin: (pin) {
                if (data.renaming) return;
                _nameInput.commit();
                context.read<PersonBloc>().add(PersonPinRequested(pin));
              },
            ),
            AppButton(
              label: context.l.mergeEllipsis,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.titleBar,
              icon: Symbols.merge_rounded,
              onPressed: data.loading || data.renaming || data.pinning ? null : _merge,
            ),
          ],
        );
      },
    );
  }

  Widget _buildTitle(BuildContext context, PersonSummary? person, String subtitle, bool saving) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPersonMetrics.titleBarPaddingY),
      child: Align(
        alignment: Alignment.centerLeft,
        heightFactor: 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: AppPersonMetrics.titleTextGap,
          children: [
            PersonNameInput(
              name: person?.name,
              controller: _nameInput,
              saving: saving,
              onRename: (name) => context.read<PersonBloc>().add(PersonRenameRequested(name)),
              onEditingEnded: widget.onEditingEnded,
              enabled: person != null,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppPersonMetrics.titleNameMaxWidth),
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _back() {
    _nameInput.commit();
    widget.onBack?.call();
  }

  void _merge() {
    _nameInput.commit();
    widget.onMerge?.call();
  }

  static String _subtitle(En l, PersonSummary person, PersonState state) {
    final count = state.images.length;
    final String images;
    if (state.imagesFailure != null && count == 0) {
      images = l.imagesUnavailable;
    } else if (state.imagesLoading && count == 0) {
      images = l.loadingImages;
    } else if (count == 0) {
      images = l.noImages;
    } else {
      images = l.imageCount(count);
    }

    return [images, if (person.isPinned) l.pinned].join(' · ');
  }

  static Widget _avatar(En l, PersonSummary? person, ImageResolver resolver, double size) {
    final avatar = person?.avatar;
    return AppAvatar(
      image: avatar == null ? null : resolver.resolve(avatar.relativePath),
      crop: avatar == null ? null : Rect.fromLTRB(avatar.box.x1, avatar.box.y1, avatar.box.x2, avatar.box.y2),
      imageSize: avatar == null ? null : Size(avatar.imageWidth.toDouble(), avatar.imageHeight.toDouble()),
      size: size,
      placeholder: person?.displayName(l) ?? '',
      semanticLabel: person?.displayName(l) ?? '',
      empty: person == null,
    );
  }
}

class _PinAction extends StatelessWidget {
  const _PinAction({required this.person, required this.pinning, required this.onPin});

  final PersonSummary? person;
  final bool pinning;
  final ValueChanged<bool> onPin;

  @override
  Widget build(BuildContext context) {
    final person = this.person;
    final pinned = person?.isPinned ?? false;
    final tooltip = person != null && pinned ? context.l.unpinPersonTooltip : context.l.pinPersonTooltip;

    return SizedBox.square(
      dimension: AppIconButtonMetrics.minimumSize,
      child: pinning
          ? Center(
              child: PetalSpinner(size: AppPersonMetrics.titleSpinnerSize, semanticLabel: context.l.updatingPin),
            )
          : AppIconButton(
              icon: Symbols.push_pin_rounded,
              tooltip: tooltip,
              variant: pinned ? AppButtonVariant.primary : AppButtonVariant.secondary,
              onPressed: person == null ? null : () => onPin(!pinned),
            ),
    );
  }
}
