import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../shared/person_picker_row.dart';
import '../../shared/picker_pane_layout.dart';
import '../merge_bloc.dart';

/// The scrollable merge picker: preview, search, rows and help copy.
///
/// Built only when [MergeState.target] is available; the page owns the title bar and the loading/error states.
class MergeContent extends StatefulWidget {
  const MergeContent({
    super.key,
    required this.state,
    required this.resolver,
    required this.onQueryChanged,
    required this.onPersonToggled,
  });

  final MergeState state;
  final ImageResolver resolver;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onPersonToggled;

  @override
  State<MergeContent> createState() => _MergeContentState();
}

class _MergeContentState extends State<MergeContent> {
  late final TextEditingController _query = TextEditingController(text: widget.state.query);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final target = state.target!;

    return PickerPaneLayout(
      left: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppMergePreview(
            target: _mergePerson(context.l, target),
            sources: [for (final person in state.selectedPeople) _mergePerson(context.l, person)],
          ),
          const SizedBox(height: 4),
          Text(context.l.targetKeepsCaption, style: context.typography.bodySm.copyWith(color: context.colors.textDim)),
          AppInlineMessage(
            visible: state.submitFailure != null,
            childPadding: EdgeInsetsGeometry.only(top: 12),
            message: state.submitFailure?.message(context.l) ?? '',
            tone: AppInlineMessageTone.danger,
          ),
          const SizedBox(height: 16),
          Text(context.l.mergeExplanation, style: context.typography.bodySm.copyWith(color: context.colors.textDim)),
        ],
      ),
      search: AppSearchField(
        controller: _query,
        hintText: context.l.searchPeopleHint,
        clearTooltip: context.l.clearSearchTooltip,
        enabled: !state.submitting,
        onChanged: widget.onQueryChanged,
      ),
      rows: ListView(children: _rowWidgets(context, state)),
    );
  }

  List<Widget> _rowWidgets(BuildContext context, MergeState state) {
    if (state.visiblePeople.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            context.l.noPeopleMatchSearch,
            style: context.typography.bodySm.copyWith(color: context.colors.textDim),
          ),
        ),
      ];
    }
    return [
      for (final person in state.visiblePeople)
        PersonPickerRow(
          person: person,
          resolver: widget.resolver,
          selected: state.selectedIds.contains(person.id),
          showSelection: true,
          enabled: !state.submitting,
          onTap: () => widget.onPersonToggled(person.id),
        ),
    ];
  }

  AppMergePerson _mergePerson(En l, PersonSummary person) {
    final avatar = person.avatar;
    return AppMergePerson(
      name: person.displayName(l),
      image: avatar == null ? null : widget.resolver.resolve(avatar.relativePath),
      crop: avatar == null ? null : Rect.fromLTRB(avatar.box.x1, avatar.box.y1, avatar.box.x2, avatar.box.y2),
      imageSize: avatar == null ? null : Size(avatar.imageWidth.toDouble(), avatar.imageHeight.toDouble()),
    );
  }
}
