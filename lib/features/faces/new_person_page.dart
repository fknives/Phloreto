import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'new_person_bloc.dart';
import 'widgets/new_person_body.dart';
import 'widgets/new_person_title_bar.dart';

class NewPersonPage extends StatelessWidget {
  const NewPersonPage({super.key, required this.relativePath, required this.faceId});

  final String relativePath;
  final int faceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NewPersonBloc>(
      create: (context) => NewPersonBloc(
        relativePath: relativePath,
        faceId: faceId,
        people: context.read(),
        images: context.read(),
        details: context.read(),
      )..add(const NewPersonStarted()),
      child: _NewPersonPageView(relativePath: relativePath),
    );
  }
}

class _NewPersonPageView extends StatelessWidget {
  const _NewPersonPageView({required this.relativePath});

  final String relativePath;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => _back(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: BlocListener<NewPersonBloc, NewPersonState>(
            listenWhen: (previous, current) => current.created != null && previous.created == null,
            listener: (context, state) => _finish(context, state.created!),
            child: Column(
              children: [
                NewPersonTitleBar(onBack: () => _back(context)),
                const Expanded(child: NewPersonBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _back(BuildContext context) => NavigationRoutes.backFromNewPerson(context, relativePath);

  void _finish(BuildContext context, PersonSummary person) =>
      NavigationRoutes.fromNewPersonToPerson(context, person.id);
}
