import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'sync_bloc/sync_bloc.dart';
import 'widgets/sync_close_folder_section.dart';
import 'widgets/sync_configuration_section.dart';
import 'widgets/sync_controls_section.dart';
import 'widgets/sync_header_section.dart';
import 'widgets/sync_library_section.dart';
import 'widgets/sync_notices.dart';
import 'widgets/sync_storage_section.dart';

/// What [SyncPageBody] should render for the current [SyncState].
enum _SyncView { loading, error, content }

typedef _SyncGate = ({_SyncView view, AppFailureReason? failureReason});

class SyncPage extends StatelessWidget {
  const SyncPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SyncBloc>(
      create: (context) => SyncBloc(context.read(), context.read(), context.read())..add(const SyncStarted()),
      child: const SyncPageBody(),
    );
  }
}

/// The sync screen body. Expects a [SyncBloc] ancestor.
class SyncPageBody extends StatelessWidget {
  const SyncPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _SyncGate>(
      selector: _syncViewState,
      builder: (context, gate) => switch (gate.view) {
        _SyncView.loading => Center(child: PetalSpinner(size: 48, semanticLabel: context.l.loading)),
        _SyncView.error => Center(
          child: AppErrorState(
            title: context.l.couldNotReadLibraryTitle,
            message: context.l.failureMessage(gate.failureReason!),
            onRetry: () => context.read<SyncBloc>().add(const SyncRetryRequested()),
            retryLabel: context.l.tryAgain,
          ),
        ),
        _SyncView.content => SingleChildScrollView(
          padding: EdgeInsets.all(context.layout.pagePadding),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SyncHeaderSection(),
                  SizedBox(height: 24),
                  SyncLibrarySection(),
                  SyncControlsSection(),
                  SyncConfigurationSection(),
                  SyncStorageSection(),
                  SyncNotices(),
                  SyncCloseFolderSection(),
                ],
              ),
            ),
          ),
        ),
      },
    );
  }

  static _SyncGate _syncViewState(SyncState state) {
    final failureReason = state.storage == null ? state.failure?.reason : null;
    final _SyncView view;
    if (state.storage == null && state.loading) {
      view = _SyncView.loading;
    } else if (failureReason != null) {
      view = _SyncView.error;
    } else if (state.snapshot == null) {
      view = _SyncView.loading;
    } else {
      view = _SyncView.content;
    }
    return (view: view, failureReason: failureReason);
  }
}
