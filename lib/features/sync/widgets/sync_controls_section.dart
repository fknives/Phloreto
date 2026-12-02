import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../scan_bloc.dart';
import '../sync_bloc/sync_bloc.dart';
import 'sync_formats.dart';
import 'sync_section.dart';

class SyncControlsSection extends StatelessWidget {
  const SyncControlsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SyncSection(title: context.l.syncTitle, description: context.l.syncDescription, child: _SyncControls());
  }
}

class _SyncControls extends StatelessWidget {
  const _SyncControls();

  @override
  Widget build(BuildContext context) => BlocBuilder<ScanBloc, ScanState>(
    builder: (context, scan) {
      final progress = scan.progress;
      final phase = progress.phase;
      final isRunning = scan.isRunning;
      final stopping = phase == ScanPhase.stopping;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedCrossFade(
            firstChild: _ProgressWidget(stopping: stopping, progress: progress),
            secondChild: _IdleOrStopped(isCancelled: phase == ScanPhase.cancelled),
            crossFadeState: isRunning ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: Duration(milliseconds: 200),
          ),
          _CompletedBlock(phase: phase, scan: scan),
          AppInlineMessage(
            visible: phase == ScanPhase.failed && progress.error != null,
            childPadding: EdgeInsetsGeometry.only(top: 10),
            tone: AppInlineMessageTone.danger,
            message: context.l.failureMessage(progress.error ?? AppFailureReason.noLibraryOpen),
          ),
        ],
      );
    },
  );
}

class _ProgressWidget extends StatelessWidget {
  const _ProgressWidget({required this.stopping, required this.progress});

  final bool stopping;
  final ScanProgress progress;

  @override
  Widget build(BuildContext context) {
    final spinnerSize = MediaQuery.textScalerOf(context).scale(14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AppButton(
              label: stopping ? context.l.stopping : context.l.stop,
              variant: AppButtonVariant.secondary,
              onPressed: stopping ? null : () => context.read<ScanBloc>().add(const CancelScanRequested()),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                PetalSpinner.tint(
                  size: spinnerSize,
                  color: context.colors.textMuted,
                  semanticLabel: context.l.syncing,
                  scaleWithText: true,
                ),
                Flexible(
                  child: Text(
                    context.l.progress(
                      SyncFormats.count(progress.processed),
                      SyncFormats.count(progress.total),
                      _percent(progress),
                    ),
                    style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppMeter(value: progress.fraction, color: context.colors.success),
        const SizedBox(height: 6),
        Text(
          _progressDetail(context, progress),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
      ],
    );
  }

  static int _percent(ScanProgress progress) => (progress.fraction * 100).round();

  static String _progressDetail(BuildContext context, ScanProgress progress) {
    final remaining = (progress.total - progress.processed).clamp(0, progress.total);
    final current = progress.currentFile;
    final base = context.l.remaining(SyncFormats.count(remaining));
    return current == null ? base : '$base · ${context.l.currentFile(current)}';
  }
}

class _IdleOrStopped extends StatelessWidget {
  const _IdleOrStopped({required this.isCancelled});

  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        BlocSelector<SyncBloc, SyncState, bool>(
          selector: (state) => state.busy,
          builder: (context, busy) => AppButton(
            label: context.l.startSync,
            icon: Symbols.sync_rounded,
            onPressed: busy ? null : () => context.read<ScanBloc>().add(const StartScanRequested()),
          ),
        ),
        if (isCancelled)
          Text(context.l.stopped, style: context.typography.bodySm.copyWith(color: context.colors.textMuted)),
      ],
    );
  }
}

class _CompletedBlock extends StatelessWidget {
  const _CompletedBlock({required this.scan, required this.phase});

  final ScanState scan;
  final ScanPhase phase;

  @override
  Widget build(BuildContext context) {
    final warningFailures = scan.progress.warningFailures;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppInlineMessage(
          visible: phase == ScanPhase.completed,
          childPadding: EdgeInsetsGeometry.only(top: 10),
          message: context.l.complete(_runSummary(context, scan)),
          tone: AppInlineMessageTone.success,
        ),
        AppInlineMessage(
          visible: phase == ScanPhase.completed && warningFailures != null,
          childPadding: EdgeInsetsGeometry.only(top: 10),
          message: context.l.scanWarning(warningFailures ?? 0),
          tone: AppInlineMessageTone.warning,
        ),
      ],
    );
  }

  static String _runSummary(BuildContext context, ScanState scan) {
    final progress = scan.progress;
    final parts = <String>[
      if (scan.finishedAt != null) context.l.finishedAt(SyncFormats.clock(scan.finishedAt!)),
      context.l.fileCount(progress.processed),
      if (progress.elapsed > Duration.zero) SyncFormats.duration(context.l, progress.elapsed),
    ];
    return parts.join(' · ');
  }
}
