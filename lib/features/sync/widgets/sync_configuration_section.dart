import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../scan_bloc.dart';
import '../sync_bloc/sync_bloc.dart';
import 'sync_section.dart';

class SyncConfigurationSection extends StatelessWidget {
  const SyncConfigurationSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SyncSection(
      title: context.l.configurationTitle,
      description: context.l.configurationDescription,
      trailing: _ResetButton(),
      child: _ConfigurationFields(),
    );
  }
}

class _ResetButton extends StatelessWidget {
  const _ResetButton();

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: context.l.resetToRecommended,
      variant: AppButtonVariant.ghost,
      size: AppButtonSize.sm,
      icon: Symbols.restart_alt_rounded,
      onPressed: () => context.read<SyncBloc>().add(
        SyncConfigChanged(
          minScore: RecognitionConfig.defaults.minScore,
          nmsThreshold: RecognitionConfig.defaults.nmsThreshold,
          maxDistance: RecognitionConfig.defaults.maxDistance,
          minFaces: RecognitionConfig.defaults.minFaces,
        ),
      ),
    );
  }
}

typedef _ConfigSlice = ({RecognitionConfig draft, bool applying, bool busy, bool dirty, bool detectionDirty});

class _ConfigurationFields extends StatelessWidget {
  const _ConfigurationFields();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _ConfigSlice>(
      selector: (state) => (
        draft: state.draft,
        applying: state.applying,
        busy: state.busy,
        dirty: state.isDirty,
        detectionDirty: state.detectionDirty,
      ),
      builder: (context, slice) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNumberField(
              label: context.l.minScoreLabel,
              description: context.l.minScoreDescription,
              tooltip: context.l.minScoreTooltip,
              value: slice.draft.minScore,
              min: 0.1,
              max: 0.95,
              textMax: 0.95,
              decimals: 2,
              enabled: !slice.busy,
              onChanged: (value) => context.read<SyncBloc>().add(SyncConfigChanged(minScore: value)),
            ),
            AppNumberField(
              label: context.l.nmsLabel,
              description: context.l.nmsDescription,
              tooltip: context.l.nmsTooltip,
              value: slice.draft.nmsThreshold,
              min: 0.1,
              max: 0.9,
              textMax: 0.9,
              decimals: 2,
              enabled: !slice.busy,
              onChanged: (value) => context.read<SyncBloc>().add(SyncConfigChanged(nmsThreshold: value)),
            ),
            AppNumberField(
              label: context.l.maxDistanceLabel,
              description: context.l.maxDistanceDescription,
              tooltip: context.l.maxDistanceTooltip,
              value: slice.draft.maxDistance,
              min: 0.1,
              max: 1.0,
              textMax: 1.0,
              decimals: 2,
              enabled: !slice.busy,
              onChanged: (value) => context.read<SyncBloc>().add(SyncConfigChanged(maxDistance: value)),
            ),
            AppNumberField(
              label: context.l.minFacesLabel,
              description: context.l.minFacesDescription,
              tooltip: context.l.minFacesTooltip,
              value: slice.draft.minFaces.toDouble(),
              min: 1,
              max: 15,
              textMax: 100,
              enabled: !slice.busy,
              onChanged: (value) => context.read<SyncBloc>().add(SyncConfigChanged(minFaces: value.round())),
            ),
            _ConfigWarning(slice: slice),
          ],
        );
      },
    );
  }
}

class _ConfigWarning extends StatelessWidget {
  const _ConfigWarning({required this.slice});

  final _ConfigSlice slice;

  @override
  Widget build(BuildContext context) {
    final message = slice.detectionDirty ? context.l.detectionSettingsWarning : context.l.groupingSettingsWarning;
    return AppInlineMessage(
      visible: slice.dirty,
      childPadding: EdgeInsetsGeometry.only(top: 12),
      message: message,
      tone: AppInlineMessageTone.warning,
      actions: [
        AppButton(
          label: context.l.discard,
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.sm,
          onPressed: () => context.read<SyncBloc>().add(const SyncConfigDiscarded()),
        ),
        BlocSelector<ScanBloc, ScanState, bool>(
          selector: (state) => state.isRunning,
          builder: (context, scanning) => AppButton(
            label: slice.detectionDirty ? context.l.applyAndRebuild : context.l.apply,
            size: AppButtonSize.sm,
            loading: slice.applying,
            onPressed: !scanning && !slice.busy ? () => context.read<SyncBloc>().add(const SyncConfigApplied()) : null,
          ),
        ),
      ],
    );
  }
}
