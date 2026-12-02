import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../sync_bloc/sync_bloc.dart';
import 'sync_section.dart';

class SyncCloseFolderSection extends StatelessWidget {
  const SyncCloseFolderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SyncSection(
      title: context.l.folderTitle,
      description: context.l.folderDescription,
      child: BlocSelector<SyncBloc, SyncState, ({bool busy, bool closing})>(
        selector: (state) => (busy: state.busy, closing: state.closing),
        builder: (context, slice) => AppButton(
          label: context.l.closeFolder,
          icon: Symbols.folder_off_rounded,
          variant: AppButtonVariant.secondary,
          expanded: context.layout.isCompact,
          loading: slice.closing,
          onPressed: slice.busy ? null : () => context.read<SyncBloc>().add(const SyncCloseFolderRequested()),
        ),
      ),
    );
  }
}
