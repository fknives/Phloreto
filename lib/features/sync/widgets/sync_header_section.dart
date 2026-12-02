import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../sync_bloc/sync_bloc.dart';

class SyncHeaderSection extends StatelessWidget {
  const SyncHeaderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, String?>(
      selector: (state) => state.snapshot?.folderPath,
      builder: (context, folderPath) {
        if (folderPath == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(context.l.syncTitle, style: context.typography.h2.copyWith(color: context.colors.text)),
            Text(
              folderPath,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
            ),
          ],
        );
      },
    );
  }
}
