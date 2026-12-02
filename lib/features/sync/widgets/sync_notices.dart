import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../sync_bloc/sync_bloc.dart';

class SyncNotices extends StatelessWidget {
  const SyncNotices({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, ({SyncNotice? notice, AppFailureReason? failure})>(
      selector: (state) => (notice: state.notice, failure: state.failure?.reason),
      builder: (context, notices) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppInlineMessage(
              childPadding: const EdgeInsets.only(top: 16),
              visible: notices.notice != null,
              message: notices.notice == null ? '' : _noticeMessage(context.l, notices.notice!),
              tone: AppInlineMessageTone.success,
            ),
            AppInlineMessage(
              childPadding: const EdgeInsets.only(top: 16),
              visible: notices.failure != null,
              message: notices.failure == null ? '' : context.l.failureMessage(notices.failure!),
              tone: AppInlineMessageTone.danger,
            ),
          ],
        );
      },
    );
  }

  static String _noticeMessage(En l, SyncNotice notice) => switch (notice) {
    SyncNotice.detectionSettingsApplied => l.settingsAppliedDetection,
    SyncNotice.groupingSettingsApplied => l.settingsAppliedCluster,
    SyncNotice.settingsUnchanged => l.settingsUnchanged,
    SyncNotice.vectorIndexCleared => l.vectorIndexCleared,
    SyncNotice.databaseDeleted => l.databaseDeleted,
  };
}
