import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../shared/person_picker_row.dart';
import '../../shared/picker_pane_layout.dart';
import '../reassign_bloc.dart';
import 'face_summary.dart';

/// The reassign content: face header, messages, search and person rows.
class ReassignView extends StatefulWidget {
  const ReassignView({
    super.key,
    required this.state,
    required this.resolver,
    required this.onBack,
    required this.onQueryChanged,
    required this.onPersonSelected,
    required this.onConfirm,
    required this.onNewPerson,
    required this.onRetry,
  });

  final ReassignState state;
  final ImageResolver resolver;
  final VoidCallback onBack;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onPersonSelected;
  final VoidCallback onConfirm;
  final VoidCallback onNewPerson;
  final VoidCallback onRetry;

  @override
  State<ReassignView> createState() => _ReassignViewState();
}

class _ReassignViewState extends State<ReassignView> {
  late final TextEditingController _query = TextEditingController(text: widget.state.query);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.state.selectedPerson;

    return Column(
      children: [
        AppTitleBar(
          title: context.l.assignFaceToPersonTitle,
          onBack: widget.onBack,
          backTooltip: context.l.back,
          actions: [
            AppButton(
              label: selected == null ? context.l.assignFace : context.l.assignTo(selected.displayName(context.l)),
              size: AppButtonSize.titleBar,
              loading: widget.state.submitting,
              onPressed: widget.state.canAssign ? widget.onConfirm : null,
            ),
          ],
        ),
        Expanded(child: _body(context)),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final state = widget.state;
    final face = state.face;
    final image = state.image;

    if (state.loading && face == null) {
      return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
    }

    final failure = state.loadFailure;
    if (failure != null || face == null || image == null) {
      return Center(
        child: AppErrorState(
          title: context.l.couldNotOpenFaceTitle,
          message: failure?.message(context.l) ?? context.l.faceNoLongerExists,
          onRetry: widget.onRetry,
          retryLabel: context.l.tryAgain,
        ),
      );
    }

    return PickerPaneLayout(
      left: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FaceSummary(face: face, image: image, resolver: widget.resolver),
          const SizedBox(height: 12),
          Text(
            context.l.reassignExplanation,
            style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
          ),
          const SizedBox(height: 12),
          AppInlineMessage(
            visible: state.assignedTo != null,
            childPadding: const EdgeInsets.only(bottom: 12),
            message: context.l.faceAssignedTo(state.assignedTo?.displayName(context.l) ?? ''),
            tone: AppInlineMessageTone.success,
          ),
          AppInlineMessage(
            visible: state.actionFailure != null,
            childPadding: const EdgeInsets.only(bottom: 12),
            message: state.actionFailure?.message(context.l) ?? '',
            tone: AppInlineMessageTone.danger,
          ),
          AppPersonPickerRow(
            name: context.l.createNewPerson,
            avatarPlaceholder: context.l.newPersonAvatarPlaceholder,
            enabled: !state.submitting,
            onTap: widget.onNewPerson,
          ),
          const SizedBox(height: 16),
          Text(
            context.l.reassignPinsExplanation,
            style: context.typography.bodySm.copyWith(color: context.colors.textDim),
          ),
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

  List<Widget> _rowWidgets(BuildContext context, ReassignState state) {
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
          selected: state.selectedPersonId == person.id,
          showSelection: true,
          enabled: !state.submitting,
          trailing: state.submittingPersonId == person.id
              ? PetalSpinner(size: 16, semanticLabel: context.l.movingFace)
              : null,
          onTap: () => widget.onPersonSelected(person.id),
        ),
    ];
  }
}
