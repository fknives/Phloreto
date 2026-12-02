import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../new_person_bloc.dart';

/// Title bar for the new-person screen. Reads the CTA slice from the bloc.
class NewPersonTitleBar extends StatelessWidget {
  const NewPersonTitleBar({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NewPersonBloc, NewPersonState, ({bool canCreate, bool submitting})>(
      selector: (state) => (canCreate: state.canCreate, submitting: state.submitting),
      builder: (context, slice) => AppTitleBar(
        title: context.l.newPersonTitle,
        onBack: onBack,
        backTooltip: context.l.back,
        actions: [
          AppButton(
            label: context.l.createPerson,
            size: AppButtonSize.titleBar,
            loading: slice.submitting,
            onPressed: slice.canCreate
                ? () => context.read<NewPersonBloc>().add(const NewPersonCreateRequested())
                : null,
          ),
        ],
      ),
    );
  }
}
