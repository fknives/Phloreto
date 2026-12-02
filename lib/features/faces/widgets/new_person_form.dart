import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../new_person_bloc.dart';

/// Name form for a new person. Reads submitting/failure and dispatches to the bloc.
class NewPersonForm extends StatefulWidget {
  const NewPersonForm({super.key});

  @override
  State<NewPersonForm> createState() => _NewPersonFormState();
}

class _NewPersonFormState extends State<NewPersonForm> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: context.read<NewPersonBloc>().state.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<NewPersonBloc, NewPersonState, ({bool submitting, AppFailure? submitFailure})>(
      selector: (state) => (submitting: state.submitting, submitFailure: state.submitFailure),
      builder: (context, slice) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            labelText: context.l.nameLabel,
            autofocus: true,
            textInputAction: TextInputAction.done,
            enabled: !slice.submitting,
            onChanged: (name) => context.read<NewPersonBloc>().add(NewPersonNameChanged(name)),
            onSubmitted: (_) {
              final bloc = context.read<NewPersonBloc>();
              bloc.add(NewPersonNameChanged(_name.text));
              bloc.add(const NewPersonCreateRequested());
            },
          ),
          AppInlineMessage(
            visible: slice.submitFailure != null,
            childPadding: EdgeInsetsGeometry.only(top: 8),
            message: slice.submitFailure?.message(context.l) ?? '',
            tone: AppInlineMessageTone.danger,
          ),
          SizedBox(height: 8),
          Text(
            context.l.exactlyOneFaceAssigned,
            style: context.typography.bodySm.copyWith(color: context.colors.textDim),
          ),
        ],
      ),
    );
  }
}
