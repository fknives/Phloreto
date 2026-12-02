import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../sync_bloc/sync_bloc.dart';
import 'sync_formats.dart';
import 'sync_section.dart';
import 'sync_stats_grid.dart';

typedef _LibraryStats = ({int images, int processed, int failed, int missing, int? faces, int? people, int? named});

class SyncLibrarySection extends StatelessWidget {
  const SyncLibrarySection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<SyncBloc, SyncState, _LibraryStats>(
      selector: (state) => (
        images: state.snapshot?.imageCount ?? 0,
        processed: state.snapshot?.processedCount ?? 0,
        failed: state.snapshot?.failedCount ?? 0,
        missing: state.snapshot?.missingCount ?? 0,
        faces: state.syncing ? null : state.storage?.faceCount ?? 0,
        people: state.syncing ? null : state.storage?.personCount ?? 0,
        named: state.syncing ? null : state.storage?.namedPersonCount ?? 0,
      ),
      builder: (context, stats) {
        return SyncSection(
          title: context.l.libraryTitle,
          description: context.l.libraryDescription,
          first: true,
          child: SyncStatsGrid(
            compact: context.layout.isCompact,
            cards: [
              AppStatCard(label: context.l.statImages, value: SyncFormats.count(stats.images)),
              AppStatCard(label: context.l.statProcessed, value: SyncFormats.count(stats.processed)),
              AppStatCard(
                label: context.l.statFailed,
                value: SyncFormats.count(stats.failed),
                description: stats.failed == 0 ? null : context.l.retryOnNextSync,
              ),
              AppStatCard(
                label: context.l.statMissing,
                value: SyncFormats.count(stats.missing),
                description: stats.missing == 0 ? null : context.l.noLongerInFolder,
              ),
              AppStatCard(
                label: context.l.statFaces,
                value: stats.faces == null ? '' : SyncFormats.count(stats.faces!),
              ),
              AppStatCard(
                label: context.l.statPeople,
                value: stats.people == null ? '' : SyncFormats.count(stats.people!),
                description: stats.named == null ? '' : context.l.namedCount(stats.named!),
              ),
            ],
          ),
        );
      },
    );
  }
}
