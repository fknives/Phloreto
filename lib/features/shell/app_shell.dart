import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../app/language_cubit.dart';
import '../../app/theme_mode_cubit.dart';
import '../../app/version_cubit.dart';
import '../library/library_cubit.dart';
import '../shared/language_button.dart';
import '../shared/theme_mode_label.dart';
import '../sync/scan_bloc.dart';

/// The app shell used by the router.
///
/// Reads the app-level cubits only where their values are rendered,
/// so scan progress and library changes do not rebuild the shell content.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return AppShellView(
      rail: _ShellRail(navigationShell: navigationShell),
      child: navigationShell,
    );
  }
}

/// Pure shell layout: rail on the left, content on the right.
///
/// Used by Widgetbook and goldens so they do not need the app's blocs.
class AppShellView extends StatelessWidget {
  const AppShellView({super.key, required this.rail, required this.child});

  final Widget rail;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rail,
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _ShellRail extends StatelessWidget {
  const _ShellRail({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;

    final scan = context.select<ScanBloc, ({double? fraction, String? label})>((bloc) {
      final state = bloc.state;
      return (
        fraction: state.isRunning ? state.fraction : null,
        label: state.isRunning ? '${state.progress.processed} / ${state.progress.total}' : null,
      );
    });
    final missingCount = context.select<LibraryCubit, int>((cubit) => cubit.state.snapshot?.missingCount ?? 0);
    final themeMode = context.watch<ThemeModeCubit>().state;
    final locale = context.watch<LanguageCubit>().state;
    final version = context.watch<VersionCubit>().state;

    return AppRail(
      compact: layout.isCompact,
      width: layout.railWidth,
      selectedIndex: navigationShell.currentIndex,
      onSelect: (index) => navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
      version: version,
      themeMode: themeMode,
      themeModeLabel: (mode) => themeModeLabel(context.l, mode),
      onCycleTheme: () => context.read<ThemeModeCubit>().cycle(),
      languageLabel: languageLabel(context.l, locale),
      onCycleLanguage: () => context.read<LanguageCubit>().cycle(),
      progress: scan.fraction,
      progressLabel: scan.label,
      items: [
        AppRailItem(icon: Symbols.photo_library_rounded, label: context.l.photosTab),
        AppRailItem(icon: Symbols.people_rounded, label: context.l.peopleTab),
        AppRailItem(
          icon: Symbols.sync_rounded,
          label: context.l.syncTab,
          badgeLabel: _badgeLabel(context, missingCount),
        ),
      ],
    );
  }

  String? _badgeLabel(BuildContext context, int count) {
    if (count <= 0) return null;
    if (count > 99) return context.l.badgeOverflow;
    return "$count";
  }
}
