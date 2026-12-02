import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/navigation_routes.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'merge_bloc.dart';
import 'widgets/merge_view.dart';

class MergePage extends StatelessWidget {
  const MergePage({super.key, required this.personId});

  final int personId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MergeBloc>(
      create: (context) => MergeBloc(personId: personId, repository: context.read())..add(const MergeStarted()),
      child: _MergePageView(personId: personId),
    );
  }
}

class _MergePageView extends StatelessWidget {
  const _MergePageView({required this.personId});

  final int personId;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => _leave(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: context.colors.background,
          body: BlocConsumer<MergeBloc, MergeState>(
            listenWhen: (previous, current) => current.merged && !previous.merged,
            listener: (context, state) => _leave(context),
            builder: (context, state) => MergeView(
              state: state,
              resolver: context.read<ImageResolver>(),
              onBack: () => _leave(context),
              onQueryChanged: (query) => context.read<MergeBloc>().add(MergeQueryChanged(query)),
              onPersonToggled: (id) => context.read<MergeBloc>().add(MergePersonToggled(id)),
              onMerge: () => context.read<MergeBloc>().add(const MergeRequested()),
              onRetry: () => context.read<MergeBloc>().add(const MergeRetryRequested()),
            ),
          ),
        ),
      ),
    );
  }

  void _leave(BuildContext context) => NavigationRoutes.backFromMerge(context, personId);
}
