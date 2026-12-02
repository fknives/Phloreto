import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import '../../app/theme_mode_cubit.dart';
import '../../domain/domain.dart';
import '../library/library_cubit.dart';
import '../shared/language_button.dart';
import '../shared/theme_mode_label.dart';

class PickerPage extends StatelessWidget {
  const PickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = context.layout.isCompact;
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(context.layout.pagePadding),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppPickerMetrics.panelMaxWidth),
                  child: AppPanel(
                    padding: EdgeInsets.all(
                      compact ? AppPickerMetrics.compactPanelPadding : AppPickerMetrics.panelPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Center(child: PhloretoMark(size: AppPickerMetrics.markSize)),
                        const SizedBox(height: AppPickerMetrics.markGap),
                        Text(
                          context.l.welcomeTitle,
                          textAlign: TextAlign.center,
                          style: context.typography.h1.copyWith(color: context.colors.text),
                        ),
                        const SizedBox(height: AppPickerMetrics.headlineGap),
                        Text(
                          context.l.welcomeBody,
                          textAlign: TextAlign.center,
                          style: context.typography.bodyLg.copyWith(color: context.colors.textMuted),
                        ),
                        const SizedBox(height: AppPickerMetrics.ctaGap),
                        _PickerAction(),
                        const SizedBox(height: AppPickerMetrics.footerGap),
                        const _PickerFooter(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: context.layout.pagePadding,
            right: context.layout.pagePadding,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [LanguageButton(), _PickerThemeButton()],
            ),
          ),
        ],
      ),
    );
  }
}

/// The only part of the page that depends on the library state.
class _PickerAction extends StatelessWidget {
  const _PickerAction();

  @override
  Widget build(BuildContext context) => BlocBuilder<LibraryCubit, LibraryState>(
    builder: (context, library) {
      if (library.status == LibraryStatus.failure) {
        return AppErrorState.inline(
          title: context.l.couldNotOpenFolderTitle,
          message: library.failure?.message(context.l) ?? context.l.couldNotOpenFolderMessage,
          onRetry: library.canRetry
              ? () => context.read<LibraryCubit>().retry(confirmButtonText: context.l.selectFolder)
              : null,
          retryLabel: context.l.tryAgain,
          secondary: AppButton(
            label: context.l.chooseAnotherFolder,
            variant: library.canRetry ? AppButtonVariant.secondary : AppButtonVariant.primary,
            autofocus: !library.canRetry,
            onPressed: () => context.read<LibraryCubit>().pick(confirmButtonText: context.l.selectFolder),
          ),
        );
      }

      final ctaLabel = switch (library.status) {
        LibraryStatus.picking => context.l.waitingForFolder,
        LibraryStatus.loading => _openingLabel(context, library.openProgress),
        _ => context.l.selectFolderCta,
      };
      final status = _openingStatus(context, library.openProgress);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          AppButton(
            label: ctaLabel,
            size: AppButtonSize.lg,
            icon: Symbols.folder_open_rounded,
            loading: library.isBusy,
            autofocus: true,
            expanded: true,
            onPressed: () => context.read<LibraryCubit>().pick(confirmButtonText: context.l.selectFolder),
          ),
          if (status != null)
            Text(
              status,
              textAlign: TextAlign.center,
              style: context.typography.bodySm.copyWith(color: context.colors.textMuted),
            ),
        ],
      );
    },
  );

  static String _openingLabel(BuildContext context, LibraryOpenProgress? progress) {
    return switch (progress?.phase) {
      LibraryOpenPhase.scanningFolder => context.l.scanningFolder,
      LibraryOpenPhase.readingImageSizes => context.l.readingImageSizes,
      _ => context.l.openingLibrary,
    };
  }

  static String? _openingStatus(BuildContext context, LibraryOpenProgress? progress) {
    final imagesFound = progress?.imagesFound;

    return switch (progress?.phase) {
      null => null,
      LibraryOpenPhase.scanningFolder => null,
      LibraryOpenPhase.openingLibrary => imagesFound == null ? null : context.l.imageCount(imagesFound),
      LibraryOpenPhase.readingImageSizes => () {
        final total = progress?.total;
        if (total == null) return imagesFound == null ? null : context.l.imageCount(imagesFound);

        final sizes = context.l.imageSizesRead(progress?.completed ?? 0, total);
        final waiting = progress?.waitingToScan;
        return waiting == null ? sizes : '${context.l.waitingToScan(waiting)} · $sizes';
      }(),
    };
  }
}

/// The only part of the page that depends on the theme mode.
class _PickerThemeButton extends StatelessWidget {
  const _PickerThemeButton();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeModeCubit, ThemeMode>(
      builder: (context, mode) => AppIconButton(
        icon: AppThemeMode.icon(mode),
        tooltip: themeModeLabel(context.l, mode),
        variant: AppButtonVariant.ghost,
        onPressed: () => context.read<ThemeModeCubit>().cycle(),
      ),
    );
  }
}

class _PickerFooter extends StatelessWidget {
  const _PickerFooter();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppPickerMetrics.footerIconGap,
      children: [
        Icon(
          Symbols.desktop_windows_rounded,
          size: AppPickerMetrics.footerIconSize,
          applyTextScaling: true,
          color: context.colors.textDim,
        ),
        Flexible(
          child: Text(
            context.l.localOnlyFooter,
            textAlign: TextAlign.center,
            style: context.typography.bodySm.copyWith(color: context.colors.textDim),
          ),
        ),
      ],
    );
  }
}
