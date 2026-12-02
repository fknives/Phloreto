import 'package:flutter/material.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../merge_bloc.dart';
import 'merge_content.dart';

/// The merge page body: title bar plus the loading, error or picker content.
class MergeView extends StatelessWidget {
  const MergeView({
    super.key,
    required this.state,
    required this.resolver,
    required this.onBack,
    required this.onQueryChanged,
    required this.onPersonToggled,
    required this.onMerge,
    required this.onRetry,
  });

  final MergeState state;
  final ImageResolver resolver;
  final VoidCallback onBack;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int> onPersonToggled;
  final VoidCallback onMerge;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final target = state.target;

    return Column(
      children: [
        AppTitleBar(
          title: context.l.mergePersonsTitle,
          onBack: onBack,
          backTooltip: context.l.back,
          actions: [
            AppButton(
              label: target == null
                  ? context.l.merge
                  : context.l.mergeCountInto(state.selectedIds.length, target.displayName(context.l)),
              size: AppButtonSize.titleBar,
              loading: state.submitting,
              onPressed: state.canMerge ? onMerge : null,
            ),
          ],
        ),
        Expanded(child: _body(context, target)),
      ],
    );
  }

  Widget _body(BuildContext context, PersonSummary? target) {
    if (state.loading && target == null) {
      return Center(child: PetalSpinner(size: 32, semanticLabel: context.l.loading));
    }

    final failure = state.loadFailure;
    if (failure != null || target == null) {
      return Center(
        child: AppErrorState(
          title: context.l.couldNotOpenPersonTitle,
          message: failure?.message(context.l) ?? context.l.personNoLongerExists,
          onRetry: onRetry,
          retryLabel: context.l.tryAgain,
        ),
      );
    }

    return MergeContent(
      state: state,
      resolver: resolver,
      onQueryChanged: onQueryChanged,
      onPersonToggled: onPersonToggled,
    );
  }
}
