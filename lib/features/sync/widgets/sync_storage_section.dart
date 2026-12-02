import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart' as storage;
import 'package:phloreto_ui/phloreto_ui.dart';

import '../scan_bloc.dart';
import '../sync_bloc/sync_bloc.dart';
import 'sync_formats.dart';
import 'sync_section.dart';
import 'sync_stats_grid.dart';

class SyncStorageSection extends StatelessWidget {
  const SyncStorageSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SyncSection(
      title: context.l.storageTitle,
      description: context.l.storageDescription,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_StorageStats(), SizedBox(height: 12), _StorageActions(), _ScanningHint(), _DeleteConfirmation()],
      ),
    );
  }
}

class _StorageStats extends StatelessWidget {
  const _StorageStats();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, StorageSummary?>(
      selector: (state) => state.storage,
      builder: (context, summary) => SyncStatsGrid(
        compact: context.layout.isCompact,
        cards: [
          AppStatCard(
            label: context.l.databaseLabel,
            value: summary == null ? context.l.emptyValue : SyncFormats.bytes(context.l, summary.databaseBytes),
            description: summary == null ? null : storage.databaseFileName,
            tooltip: context.l.databaseTooltip,
          ),
          AppStatCard(
            label: context.l.walLabel,
            value: summary == null ? context.l.emptyValue : SyncFormats.bytes(context.l, summary.walBytes),
            description: summary == null ? null : '${storage.databaseFileName}-wal',
            tooltip: context.l.walTooltip,
          ),
          AppStatCard(
            label: context.l.vectorIndexLabel,
            value: summary == null ? context.l.emptyValue : SyncFormats.bytes(context.l, summary.indexBytes),
            description: summary == null ? null : storage.vectorIndexFileName,
            tooltip: context.l.vectorIndexTooltip,
          ),
        ],
      ),
    );
  }
}

class _StorageActions extends StatelessWidget {
  const _StorageActions();

  @override
  Widget build(BuildContext context) {
    final compact = context.layout.isCompact;
    const actions = [_InvalidateIndexButton(), _DeleteDatabaseButton()];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [for (final action in actions) compact ? SizedBox(width: double.infinity, child: action) : action],
    );
  }
}

typedef _InvalidateState = ({bool busy, bool invalidating});

class _InvalidateIndexButton extends StatelessWidget {
  const _InvalidateIndexButton();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _InvalidateState>(
      selector: (state) => (busy: state.busy, invalidating: state.invalidatingIndex),
      builder: (context, slice) => BlocSelector<ScanBloc, ScanState, bool>(
        selector: (state) => state.isRunning,
        builder: (context, scanning) => AppButton(
          label: context.l.invalidateIndex,
          variant: AppButtonVariant.secondary,
          loading: slice.invalidating,
          onPressed: slice.busy || scanning
              ? null
              : () => context.read<SyncBloc>().add(const SyncIndexInvalidationRequested()),
        ),
      ),
    );
  }
}

typedef _DeleteState = ({bool busy, bool deleting, bool confirmDelete});

class _DeleteDatabaseButton extends StatelessWidget {
  const _DeleteDatabaseButton();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _DeleteState>(
      selector: (state) => (busy: state.busy, deleting: state.deleting, confirmDelete: state.confirmDelete),
      builder: (context, slice) => AppButton(
        label: context.l.deleteDatabase,
        variant: AppButtonVariant.danger,
        loading: slice.deleting,
        onPressed: slice.busy || slice.confirmDelete
            ? null
            : () => context.read<SyncBloc>().add(const SyncDeleteRequested()),
      ),
    );
  }
}

class _ScanningHint extends StatelessWidget {
  const _ScanningHint();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ScanBloc, ScanState, bool>(
      selector: (state) => state.isRunning,
      builder: (context, scanning) => AnimatedReveal(
        show: scanning,
        childEdgeInsets: EdgeInsets.only(top: 8),
        child: Text(
          context.l.deletingStopsSync,
          style: context.typography.bodySm.copyWith(color: context.colors.textDim),
        ),
      ),
    );
  }
}

class _DeleteConfirmation extends StatelessWidget {
  const _DeleteConfirmation();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _DeleteState>(
      selector: (state) => (busy: state.busy, deleting: state.deleting, confirmDelete: state.confirmDelete),
      builder: (context, slice) {
        return AppInlineMessage(
          visible: slice.confirmDelete,
          childPadding: const EdgeInsets.only(top: 12),
          message: context.l.deleteDatabaseConfirmation,
          tone: AppInlineMessageTone.danger,
          actions: [
            AppButton(
              label: context.l.cancel,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.sm,
              onPressed: () => context.read<SyncBloc>().add(const SyncDeleteCancelled()),
            ),
            AppButton(
              label: context.l.deleteAction,
              variant: AppButtonVariant.dangerFilled,
              size: AppButtonSize.sm,
              loading: slice.deleting,
              onPressed: slice.busy ? null : () => context.read<SyncBloc>().add(const SyncDeleteConfirmed()),
            ),
          ],
        );
      },
    );
  }
}
