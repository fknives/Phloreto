import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/data/repositories/repositories.dart';
import 'package:phloreto/data/services/services.dart';
import 'package:phloreto/data/sources/sources.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/platform/app_log.dart';
import 'package:phloreto/platform/noop_app_log.dart';
import 'package:phloreto/platform/platform.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';

import 'app_shutdown.dart';
import 'language_cubit.dart';
import 'router.dart';
import 'theme_mode_cubit.dart';
import 'version_cubit.dart';

class PhloretoApp extends StatelessWidget {
  const PhloretoApp({super.key, this.log = const NoopAppLog()});

  final AppLog log;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppLog>.value(value: log),
        Provider<LibrarySession>(
          create: (context) => LibrarySession(log: context.read()),
          dispose: (_, session) => unawaited(session.close()),
        ),
        Provider<ImageFolderSource>(create: (_) => ImageFolderSource()),
        Provider<ImageDimensionsReader>(create: (_) => const ImageDimensionsReader()),
        Provider<LibraryRepository>(
          create: (context) => LibraryRepositoryImpl(context.read(), context.read(), dimensions: context.read()),
          dispose: (_, repository) => unawaited(repository.dispose()),
        ),
        Provider<SettingsRepository>(create: (context) => SettingsRepositoryImpl(context.read())),
        Provider<PeopleRepository>(create: (context) => PeopleRepositoryImpl(context.read())),
        Provider<ImageRepository>(create: (context) => ImageRepositoryImpl(context.read())),
        Provider<PreferencesRepository>(create: (context) => PreferencesRepositoryImpl()),
        Provider<GetImageDetails>(create: (context) => GetImageDetails(context.read(), context.read())),
        Provider<ScanService>(
          create: (context) => ScanServiceImpl(context.read(), context.read()),
          dispose: (_, scan) => unawaited(scan.dispose()),
        ),
        Provider<FolderPicker>(create: (_) => const FileSelectorFolderPicker()),
        Provider<RevealPathAction>(create: (_) => revealPath),
        Provider<ImageResolver>(
          create: (context) {
            final library = context.read<LibraryRepository>();
            return FileImageResolver(folderPath: () => library.snapshot?.folderPath ?? '');
          },
        ),
        BlocProvider<LibraryCubit>(create: (context) => LibraryCubit(context.read(), context.read())),
        BlocProvider<ScanBloc>(create: (context) => ScanBloc(context.read())..add(const ScanWatchStarted())),
        BlocProvider<ThemeModeCubit>(create: (_) => ThemeModeCubit()),
        BlocProvider<LanguageCubit>(create: (_) => LanguageCubit()),
        BlocProvider<VersionCubit>(create: (_) => VersionCubit()),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final AppShutdown _shutdown;

  @override
  void initState() {
    super.initState();
    final library = context.read<LibraryRepository>();
    _shutdown = AppShutdown(
      scan: context.read<ScanService>(),
      library: library,
      session: context.read<LibrarySession>(),
    );
    WidgetsBinding.instance.addObserver(this);
    _router = buildRouter(library: context.read<LibraryCubit>());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Future<AppExitResponse> didRequestAppExit() async {
    // Stop the workers and close SQLite first: that releases the native ONNX Runtime environment
    // and leaves the database clean instead of dying mid-write.
    await _shutdown.run();
    return AppExitResponse.exit;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeModeCubit, ThemeMode>(
      builder: (context, themeMode) => BlocBuilder<LanguageCubit, Locale?>(
        builder: (context, locale) => MaterialApp.router(
          onGenerateTitle: (context) => context.l.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          locale: locale,
          localizationsDelegates: const [
            LanguageDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('hu')],
          routerConfig: _router,
        ),
      ),
    );
  }
}
