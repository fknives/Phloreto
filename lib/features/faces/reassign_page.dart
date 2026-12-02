import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'reassign_bloc.dart';
import 'widgets/reassign_view.dart';

class ReassignPage extends StatelessWidget {
  const ReassignPage({super.key, required this.relativePath, required this.faceId});

  final String relativePath;
  final int faceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReassignBloc>(
      create: (context) => ReassignBloc(
        relativePath: relativePath,
        faceId: faceId,
        people: context.read(),
        images: context.read(),
        details: context.read(),
      )..add(const ReassignStarted()),
      child: _ReassignPageView(relativePath: relativePath, faceId: faceId),
    );
  }
}

class _ReassignPageView extends StatelessWidget {
  const _ReassignPageView({required this.relativePath, required this.faceId});

  final String relativePath;
  final int faceId;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => _back(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: BlocBuilder<ReassignBloc, ReassignState>(
            builder: (context, state) => ReassignView(
              state: state,
              resolver: context.read<ImageResolver>(),
              onBack: () => _back(context),
              onQueryChanged: (query) => context.read<ReassignBloc>().add(ReassignQueryChanged(query)),
              onPersonSelected: (id) => context.read<ReassignBloc>().add(ReassignPersonSelected(id)),
              onConfirm: () => context.read<ReassignBloc>().add(const ReassignConfirmationRequested()),
              onNewPerson: () => _newPerson(context),
              onRetry: () => context.read<ReassignBloc>().add(const ReassignRetryRequested()),
            ),
          ),
        ),
      ),
    );
  }

  void _back(BuildContext context) => NavigationRoutes.backFromReassign(context, relativePath);

  void _newPerson(BuildContext context) {
    context.read<ReassignBloc>().add(const ReassignMessageDismissed());
    NavigationRoutes.fromReassignToNewPerson(context, relativePath, faceId);
  }
}
