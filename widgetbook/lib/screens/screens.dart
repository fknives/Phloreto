import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:phloreto/app/language/language.dart';
import 'package:phloreto/app/language_cubit.dart';
import 'package:phloreto/app/theme_mode_cubit.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/faces/new_person_bloc.dart';
import 'package:phloreto/features/faces/reassign_bloc.dart';
import 'package:phloreto/features/faces/widgets/new_person_body.dart';
import 'package:phloreto/features/faces/widgets/new_person_title_bar.dart';
import 'package:phloreto/features/faces/widgets/reassign_view.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/features/merge/merge_bloc.dart';
import 'package:phloreto/features/merge/widgets/merge_view.dart';
import 'package:phloreto/features/people/people_page.dart';
import 'package:phloreto/features/person/person_page.dart';
import 'package:phloreto/features/photos/photos_page.dart';
import 'package:phloreto/features/picker/picker_page.dart';
import 'package:phloreto/features/shared/language_button.dart';
import 'package:phloreto/features/shared/theme_mode_label.dart';
import 'package:phloreto/features/shell/app_shell.dart';
import 'package:phloreto/features/sync/scan_bloc.dart';
import 'package:phloreto/features/sync/sync_bloc/sync_bloc.dart';
import 'package:phloreto/features/sync/sync_page.dart';
import 'package:phloreto/features/viewer/viewer_page.dart';
import 'package:phloreto/platform/reveal_path.dart';
import 'package:phloreto_ui/phloreto_ui.dart';
import 'package:provider/provider.dart';
import 'package:widgetbook/widgetbook.dart';

import '../fixtures/fixtures.dart';

Widget _shell({
  required Widget child,
  required int selectedIndex,
  int missingCount = 0,
  double? scanFraction,
  String? scanLabel,
}) {
  return _LocalizedStory(
    child: Builder(
      builder: (context) {
        final layout = context.layout;
        return AppShellView(
          rail: AppRail(
            compact: layout.isCompact,
            width: layout.railWidth,
            selectedIndex: selectedIndex,
            onSelect: (_) {},
            version: 'v0.1.0',
            themeModeLabel: (mode) => themeModeLabel(context.l, mode),
            languageLabel: languageLabel(context.l, context.watch<LanguageCubit>().state),
            onCycleLanguage: () => context.read<LanguageCubit>().cycle(),
            progress: scanFraction,
            progressLabel: scanLabel,
            items: [
              AppRailItem(icon: Symbols.photo_library_rounded, label: context.l.photosTab),
              AppRailItem(icon: Symbols.people_rounded, label: context.l.peopleTab),
              AppRailItem(icon: Symbols.sync_rounded, label: context.l.syncTab, badgeLabel: "$missingCount"),
            ],
          ),
          child: child,
        );
      },
    ),
  );
}

Widget _picker(BuildContext context, LibraryState state) {
  final themeMode = Theme.of(context).brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;
  return _LocalizedStory(
    child: MultiBlocProvider(
      providers: [
        BlocProvider<LibraryCubit>(create: (_) => PreviewLibraryCubit(state)),
        BlocProvider<ThemeModeCubit>(create: (_) => ThemeModeCubit(themeMode)),
      ],
      child: const PickerPage(),
    ),
  );
}

class _LocalizedStory extends StatelessWidget {
  const _LocalizedStory({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LanguageCubit>(
      create: (_) => LanguageCubit(),
      child: BlocBuilder<LanguageCubit, Locale?>(
        builder: (context, locale) => Localizations(
          locale: locale ?? Localizations.localeOf(context),
          delegates: const [
            LanguageDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          child: child,
        ),
      ),
    );
  }
}

const _photosReady = mockPhotosSnapshot;
const _photosEmpty = mockEmptyPhotosSnapshot;

const _syncStorage = StorageSummary(
  faceCount: 2345,
  personCount: 87,
  namedPersonCount: 6,
  databaseBytes: 13002342,
  walBytes: 1048576,
  indexBytes: 8493466,
);

class _PreviewSettings implements SettingsRepository {
  const _PreviewSettings();

  @override
  RecognitionConfig get config => RecognitionConfig.defaults;

  @override
  Future<SettingsResult<StorageSummary>> stats() async => const Ok(_syncStorage);

  @override
  Future<SettingsResult<SettingsChange>> apply(RecognitionConfig config) async => const Ok(SettingsChange.none);

  @override
  Future<SettingsResult<void>> invalidateVectorIndex() async => const Ok(null);

  @override
  Future<SettingsResult<void>> deleteDatabase() async => const Ok(null);

  @override
  Future<SettingsResult<void>> resetFaceData() async => const Ok(null);

  @override
  Future<SettingsResult<void>> recluster() async => const Ok(null);
}

class _PreviewPreferences implements PreferencesRepository {
  _PreviewPreferences({this.imageDetailsOpen = false});

  @override
  bool imageDetailsOpen;
}

class _PreviewScan implements ScanService {
  const _PreviewScan();

  @override
  Stream<ScanProgress> get updates => const Stream.empty();

  @override
  Future<AppResult<void>> start() async => const Ok(null);

  @override
  Future<void> cancel() async {}

  @override
  Future<void> cancelAndWait() async {}

  @override
  Future<void> dispose() async {}
}

class _PreviewPeople implements PeopleRepository {
  _PreviewPeople({
    this.people = const [],
    this.person,
    this.images = const [],
    this.failure,
    this.imagesFailure,
    this.loading = false,
  });

  final List<PersonSummary> people;
  final PersonSummary? person;
  final List<LibraryImage> images;
  final AppFailure? failure;
  final AppFailure? imagesFailure;
  final bool loading;

  @override
  Stream<AppResult<List<PersonSummary>>> watch() async* {
    if (loading) return;
    final failure = this.failure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield Ok(_allPeople);
  }

  @override
  Stream<AppResult<PersonSummary?>> watchPerson(int personId) async* {
    if (loading) {
      await Completer<void>().future;
      return;
    }
    final failure = this.failure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield Ok(person);
  }

  @override
  Stream<AppResult<List<LibraryImage>>> watchImagesForPerson(
    int personId, {
    ImageOrder order = ImageOrder.name,
  }) async* {
    if (loading) {
      await Completer<void>().future;
      return;
    }
    final failure = imagesFailure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield Ok(images);
  }

  @override
  Future<AppResult<List<LibraryImage>>> imageNeighboursFor(
    int personId,
    String relativePath, {
    ImageOrder order = ImageOrder.name,
  }) async {
    final failure = imagesFailure;
    if (failure != null) return Err(failure);
    return Ok(images);
  }

  @override
  Future<AppResult<void>> rename(int personId, String? name) async => const Ok(null);

  @override
  Future<AppResult<void>> setPinned(int personId, bool pinned) async => const Ok(null);

  @override
  Future<AppResult<void>> setAvatar(int personId, int? faceId) async => const Ok(null);

  @override
  Future<AppResult<void>> assignFace({required int faceId, required int personId}) async => const Ok(null);

  @override
  Future<AppResult<void>> merge({required Iterable<int> sourcePersonIds, required int targetPersonId}) async =>
      const Ok(null);

  @override
  Future<AppResult<PersonSummary>> createPersonForFace({required int faceId, required String name}) async =>
      Ok(PersonSummary(id: 1000, name: name, isPinned: true));

  List<PersonSummary> get _allPeople => [?person, ...people];
}

class _PreviewImages implements ImageRepository {
  _PreviewImages({this.faces = const [], this.loading = false, this.failure});

  final List<FaceDetails> faces;
  final bool loading;
  final AppFailure? failure;

  @override
  Stream<AppResult<List<FaceDetails>>> watchFaces(String relativePath) async* {
    if (loading) {
      await Completer<void>().future;
      return;
    }
    final failure = this.failure;
    if (failure != null) {
      yield Err(failure);
      return;
    }
    yield Ok(faces);
  }
}

Widget _people(BuildContext context, {required PeopleRepository repository, bool scaffold = false}) {
  final page = MultiProvider(
    providers: [
      Provider<PeopleRepository>.value(value: repository),
      Provider<ImageResolver>.value(value: const MockImageResolver()),
    ],
    child: const PeoplePage(),
  );
  return scaffold ? Scaffold(backgroundColor: context.colors.background, body: page) : page;
}

Widget _person(
  BuildContext context, {
  required PersonSummary? person,
  List<LibraryImage> images = const [],
  AppFailure? failure,
  AppFailure? imagesFailure,
  bool loading = false,
  Size? size,
}) {
  final repository = _PreviewPeople(
    person: person,
    images: images,
    failure: failure,
    imagesFailure: imagesFailure,
    loading: loading,
  );
  final page = MultiProvider(
    providers: [
      Provider<PeopleRepository>.value(value: repository),
      Provider<ImageResolver>.value(value: const MockImageResolver()),
    ],
    child: PersonPage(personId: person?.id ?? 1),
  );
  return size == null
      ? page
      : MediaQuery(
          data: MediaQuery.of(context).copyWith(size: size),
          child: SizedBox(width: size.width, height: size.height, child: page),
        );
}

PersonSummary get _personAlice => mockPersonSummaries().first;

PersonSummary get _personUnnamed =>
    mockPersonSummaries().firstWhere((person) => person.name == null && person.avatar != null);

Widget _sync(BuildContext context, {required SyncState state, ScanState scan = const ScanState(), Size? size}) {
  final sync = SyncBloc(
    const PreviewLibraryRepository(_photosReady),
    const _PreviewSettings(),
    const _PreviewScan(),
    initialState: state,
  );
  final page = BlocProvider<ScanBloc>(
    create: (_) => ScanBloc(const _PreviewScan(), initialState: scan)..add(const ScanWatchStarted()),
    child: BlocProvider<SyncBloc>.value(value: sync, child: const SyncPageBody()),
  );
  final body = Scaffold(backgroundColor: context.colors.background, body: page);
  return size == null
      ? body
      : MediaQuery(
          data: MediaQueryData(size: size),
          child: body,
        );
}

SyncState _syncState({
  RecognitionConfig config = RecognitionConfig.defaults,
  RecognitionConfig? draft,
  bool confirmDelete = false,
  SyncNotice? notice,
}) {
  return SyncState(
    snapshot: _photosReady,
    storage: _syncStorage,
    config: config,
    draft: draft ?? config,
    loading: false,
    confirmDelete: confirmDelete,
    notice: notice,
  );
}

Widget _photos(BuildContext context, LibrarySnapshot? snapshot, {bool scaffold = false}) {
  final page = MultiProvider(
    providers: [
      RepositoryProvider<LibraryRepository>.value(value: PreviewLibraryRepository(snapshot)),
      Provider<ImageResolver>.value(value: const MockImageResolver()),
    ],
    child: const PhotosPage(),
  );
  return scaffold ? Scaffold(backgroundColor: context.colors.background, body: page) : page;
}

List<FaceDetails> _viewerFaces({bool withFaces = true}) {
  final image = _photosReady.images.first;
  const avatarBox = ImageBox(x1: 0, y1: 0, x2: 366, y2: 366);

  return withFaces
      ? [
          FaceDetails(
            id: 1,
            imageRelativePath: image.relativePath,
            box: const ImageBox(x1: 100, y1: 120, x2: 360, y2: 620),
            score: 0.99,
            person: const PersonSummary(
              id: 1,
              name: 'Alice',
              isPinned: true,
              avatar: PersonAvatar(
                faceId: 1,
                relativePath: mockFace3,
                box: avatarBox,
                imageWidth: 366,
                imageHeight: 366,
              ),
            ),
          ),
          FaceDetails(
            id: 2,
            imageRelativePath: image.relativePath,
            box: const ImageBox(x1: 440, y1: 160, x2: 720, y2: 640),
            score: 0.97,
            person: const PersonSummary(
              id: 2,
              name: 'Bob',
              isPinned: false,
              avatar: PersonAvatar(
                faceId: 2,
                relativePath: mockFace2,
                box: avatarBox,
                imageWidth: 366,
                imageHeight: 366,
              ),
            ),
          ),
          FaceDetails(
            id: 3,
            imageRelativePath: image.relativePath,
            box: const ImageBox(x1: 860, y1: 40, x2: 1140, y2: 430),
            score: 0.91,
          ),
        ]
      : const [];
}

Widget _viewer(
  BuildContext context, {
  List<FaceDetails> faces = const [],
  AppFailure? failure,
  bool loading = false,
  bool detailsOpen = false,
  Size? size,
}) {
  const relativePath = mockPhoto;
  final library = const PreviewLibraryRepository(_photosReady);
  final images = _PreviewImages(faces: faces, loading: loading, failure: failure);
  final people = _PreviewPeople(people: mockPersonSummaries());
  final page = MultiProvider(
    providers: [
      Provider<LibraryRepository>.value(value: library),
      Provider<RevealPathAction>.value(value: _noopReveal),
      Provider<PeopleRepository>.value(value: people),
      Provider<ImageRepository>.value(value: images),
      Provider<GetImageDetails>.value(value: GetImageDetails(library, people)),
      Provider<PreferencesRepository>.value(value: _PreviewPreferences(imageDetailsOpen: detailsOpen)),
      Provider<ImageResolver>.value(value: const MockImageResolver()),
    ],
    child: ViewerPage(relativePath: relativePath),
  );
  return size == null
      ? page
      : MediaQuery(
          data: MediaQuery.of(context).copyWith(size: size),
          child: SizedBox(width: size.width, height: size.height, child: page),
        );
}

Widget _reassign(BuildContext context, ReassignState state) {
  return Scaffold(
    backgroundColor: context.colors.background,
    body: ReassignView(
      state: state,
      resolver: const MockImageResolver(),
      onBack: () {},
      onQueryChanged: (_) {},
      onPersonSelected: (_) {},
      onConfirm: () {},
      onNewPerson: () {},
      onRetry: () {},
    ),
  );
}

ReassignState _reassignState({
  bool assigned = true,
  bool loading = false,
  AppFailure? loadFailure,
  String query = '',
  int? selectedPersonId,
  int? submittingPersonId,
  PersonSummary? owner,
  PersonSummary? assignedTo,
  AppFailure? actionFailure,
  List<PersonSummary>? people,
}) {
  final roster = people ?? mockPersonSummaries();
  final image = mockPhotosSnapshot.images.first;
  final ready = !loading && loadFailure == null;
  return ReassignState(
    loading: loading,
    face: ready
        ? FaceDetails(
            id: 7,
            imageRelativePath: image.relativePath,
            box: const ImageBox(x1: 0, y1: 0, x2: 100, y2: 100),
            score: 0.9,
            person: assigned ? (owner ?? roster.first) : null,
          )
        : null,
    image: ready ? image : null,
    people: roster,
    query: query,
    selectedPersonId: selectedPersonId,
    submittingPersonId: submittingPersonId,
    assignedTo: assignedTo,
    actionFailure: actionFailure,
    loadFailure: loadFailure,
  );
}

Widget _newPerson(BuildContext context, NewPersonState state, {Size? size}) {
  final people = _PreviewPeople();
  final view = Provider<ImageResolver>.value(
    value: const MockImageResolver(),
    child: BlocProvider<NewPersonBloc>(
      create: (_) => NewPersonBloc(
        relativePath: mockPhoto,
        faceId: 7,
        people: people,
        images: _PreviewImages(),
        details: GetImageDetails(const PreviewLibraryRepository(_photosReady), people),
        initialState: state,
      ),
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: Column(
          children: [
            NewPersonTitleBar(onBack: () {}),
            const Expanded(child: NewPersonBody()),
          ],
        ),
      ),
    ),
  );
  if (size == null) return view;
  return MediaQuery(
    data: MediaQuery.of(context).copyWith(size: size),
    child: SizedBox(width: size.width, height: size.height, child: view),
  );
}

NewPersonState _newPersonState({
  String name = '',
  bool loading = false,
  AppFailure? loadFailure,
  bool submitting = false,
  AppFailure? submitFailure,
}) {
  final image = mockPhotosSnapshot.images.first;
  final ready = !loading && loadFailure == null;
  return NewPersonState(
    loading: loading,
    face: ready
        ? FaceDetails(
            id: 7,
            imageRelativePath: image.relativePath,
            box: const ImageBox(x1: 0, y1: 0, x2: 100, y2: 100),
            score: 0.9,
          )
        : null,
    image: ready ? image : null,
    name: name,
    submitting: submitting,
    submitFailure: submitFailure,
    loadFailure: loadFailure,
  );
}

List<PersonSummary> get _mergePeople => mockPersonSummaries();

Widget _merge(BuildContext context, MergeState state) {
  return Scaffold(
    backgroundColor: context.colors.background,
    body: MergeView(
      state: state,
      resolver: const MockImageResolver(),
      onBack: () {},
      onQueryChanged: (_) {},
      onPersonToggled: (_) {},
      onMerge: () {},
      onRetry: () {},
    ),
  );
}

List<WidgetbookNode> screenComponents() {
  return [
    WidgetbookComponent(
      name: 'A — Folder picker',
      useCases: [
        WidgetbookUseCase(name: 'Idle', builder: (context) => _picker(context, const LibraryState())),
        WidgetbookUseCase(
          name: 'Picking',
          builder: (context) => _picker(context, const LibraryState(status: LibraryStatus.picking)),
        ),
        WidgetbookUseCase(
          name: 'Scanning folder',
          builder: (context) => _picker(
            context,
            const LibraryState(
              status: LibraryStatus.loading,
              openProgress: LibraryOpenProgress(phase: LibraryOpenPhase.scanningFolder),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Opening library',
          builder: (context) => _picker(
            context,
            const LibraryState(
              status: LibraryStatus.loading,
              openProgress: LibraryOpenProgress(phase: LibraryOpenPhase.openingLibrary, imagesFound: 1234),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Reading image sizes',
          builder: (context) => _picker(
            context,
            const LibraryState(
              status: LibraryStatus.loading,
              openProgress: LibraryOpenProgress(
                phase: LibraryOpenPhase.readingImageSizes,
                imagesFound: 1234,
                waitingToScan: 1100,
                completed: 320,
                total: 1100,
              ),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Error',
          builder: (context) => _picker(
            context,
            const LibraryState(
              status: LibraryStatus.failure,
              failure: FolderFailure(AppFailureReason.couldNotReadFolder),
              pendingPath: '/Photos',
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'Shell',
      useCases: [
        WidgetbookUseCase(
          name: 'Photos with scan progress',
          builder: (context) => _shell(
            selectedIndex: 0,
            missingCount: 4,
            scanFraction: 1200 / 1234,
            scanLabel: '1,200 / 1,234',
            child: _photos(context, _photosReady),
          ),
        ),
        WidgetbookUseCase(
          name: 'Compact rail',
          builder: (context) => MediaQuery(
            data: const MediaQueryData(size: Size(720, 480)),
            child: _shell(
              selectedIndex: 0,
              missingCount: 4,
              scanFraction: 1200 / 1234,
              scanLabel: '1,200 / 1,234',
              child: _photos(context, _photosReady),
            ),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'B1 — Photos',
      useCases: [
        WidgetbookUseCase(name: 'Library', builder: (context) => _photos(context, _photosReady, scaffold: true)),
        WidgetbookUseCase(name: 'Empty', builder: (context) => _photos(context, _photosEmpty, scaffold: true)),
        WidgetbookUseCase(name: 'Loading', builder: (context) => _photos(context, null, scaffold: true)),
      ],
    ),
    WidgetbookComponent(
      name: 'B2 — People',
      useCases: [
        WidgetbookUseCase(
          name: 'Loaded',
          builder: (context) =>
              _people(context, repository: _PreviewPeople(people: mockPersonSummaries()), scaffold: true),
        ),
        WidgetbookUseCase(
          name: 'Empty',
          builder: (context) => _people(context, repository: _PreviewPeople(), scaffold: true),
        ),
        WidgetbookUseCase(
          name: 'Loading',
          builder: (context) => _people(context, repository: _PreviewPeople(loading: true), scaffold: true),
        ),
        WidgetbookUseCase(
          name: 'Error',
          builder: (context) => _people(
            context,
            repository: _PreviewPeople(failure: const StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase)),
            scaffold: true,
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'B3 — Sync',
      useCases: [
        WidgetbookUseCase(
          name: 'Idle',
          builder: (context) => _sync(context, state: _syncState()),
        ),
        WidgetbookUseCase(
          name: 'Running',
          builder: (context) => _sync(
            context,
            state: _syncState(),
            scan: const ScanState(
              progress: ScanProgress(
                phase: ScanPhase.running,
                total: 1234,
                processed: 1200,
                faces: 2345,
                currentFile: 'IMG_1042.jpg',
              ),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Stopping',
          builder: (context) => _sync(
            context,
            state: _syncState(),
            scan: const ScanState(progress: ScanProgress(phase: ScanPhase.stopping, total: 1234, processed: 1200)),
          ),
        ),
        WidgetbookUseCase(
          name: 'Completed with warning',
          builder: (context) => _sync(
            context,
            state: _syncState(),
            scan: const ScanState(
              progress: ScanProgress(phase: ScanPhase.completed, total: 1234, processed: 1234, warningFailures: 3),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Failed',
          builder: (context) => _sync(
            context,
            state: _syncState(),
            scan: const ScanState(
              progress: ScanProgress(
                phase: ScanPhase.failed,
                total: 1234,
                processed: 900,
                error: AppFailureReason.scanStoppedUnexpectedly,
              ),
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Dirty detection settings',
          builder: (context) =>
              _sync(context, state: _syncState(draft: RecognitionConfig.defaults.copyWith(minScore: 0.8))),
        ),
        WidgetbookUseCase(
          name: 'Delete confirmation',
          builder: (context) => _sync(context, state: _syncState(confirmDelete: true)),
        ),
        WidgetbookUseCase(
          name: 'Compact',
          builder: (context) => _sync(
            context,
            state: _syncState(draft: RecognitionConfig.defaults.copyWith(minFaces: 5)),
            size: const Size(720, 900),
          ),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'C — Image viewer',
      useCases: [
        WidgetbookUseCase(
          name: 'Faces',
          builder: (context) => _viewer(context, faces: _viewerFaces()),
        ),
        WidgetbookUseCase(
          name: 'No faces',
          builder: (context) => _viewer(context, faces: _viewerFaces(withFaces: false)),
        ),
        WidgetbookUseCase(
          name: 'Compact with details',
          builder: (context) => _viewer(context, faces: _viewerFaces(), detailsOpen: true, size: const Size(720, 900)),
        ),
        WidgetbookUseCase(name: 'Loading', builder: (context) => _viewer(context, loading: true)),
        WidgetbookUseCase(
          name: 'Error',
          builder: (context) =>
              _viewer(context, failure: const StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase)),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'D — Person',
      useCases: [
        WidgetbookUseCase(
          name: 'Loaded',
          builder: (context) => _person(context, person: _personAlice, images: _photosReady.images),
        ),
        WidgetbookUseCase(
          name: 'Unnamed',
          builder: (context) => _person(context, person: _personUnnamed, images: _photosReady.images),
        ),
        WidgetbookUseCase(
          name: 'Empty gallery',
          builder: (context) => _person(context, person: _personAlice),
        ),
        WidgetbookUseCase(
          name: 'Loading',
          builder: (context) => _person(context, person: _personAlice, loading: true),
        ),
        WidgetbookUseCase(
          name: 'Error',
          builder: (context) => _person(
            context,
            person: _personAlice,
            failure: const StorageFailure(AppFailureReason.couldNotOpenLibraryDatabase),
          ),
        ),
        WidgetbookUseCase(
          name: 'Images error',
          builder: (context) =>
              _person(context, person: _personAlice, imagesFailure: const StorageFailure(AppFailureReason.readPerson)),
        ),
        WidgetbookUseCase(
          name: 'Compact',
          builder: (context) =>
              _person(context, person: _personAlice, images: _photosReady.images, size: const Size(720, 900)),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'E — Reassign face',
      useCases: [
        WidgetbookUseCase(name: 'Assigned face', builder: (context) => _reassign(context, _reassignState())),
        WidgetbookUseCase(
          name: 'Many people',
          builder: (context) {
            final people = [
              mockPersonSummaries().first,
              for (var index = 0; index < 100; index++)
                PersonSummary(id: 100 + index, name: 'Person $index', isPinned: false),
            ];
            return _reassign(context, _reassignState(people: people));
          },
        ),
        WidgetbookUseCase(
          name: 'Unassigned face',
          builder: (context) => _reassign(context, _reassignState(assigned: false)),
        ),
        WidgetbookUseCase(
          name: 'Filtered empty',
          builder: (context) => _reassign(context, _reassignState(query: 'zzz')),
        ),
        WidgetbookUseCase(
          name: 'One selected',
          builder: (context) {
            final state = _reassignState();
            return _reassign(context, state.copyWith(selectedPersonId: state.people[1].id));
          },
        ),
        WidgetbookUseCase(
          name: 'Submitting',
          builder: (context) {
            final state = _reassignState();
            return _reassign(
              context,
              state.copyWith(selectedPersonId: state.people[1].id, submittingPersonId: state.people[1].id),
            );
          },
        ),
        WidgetbookUseCase(
          name: 'Success',
          builder: (context) {
            final people = mockPersonSummaries();
            return _reassign(context, _reassignState(owner: people[1], assignedTo: people[1]));
          },
        ),
        WidgetbookUseCase(
          name: 'Failure',
          builder: (context) =>
              _reassign(context, _reassignState(actionFailure: PeopleFailure(AppFailureReason.assignFace))),
        ),
        WidgetbookUseCase(name: 'Loading', builder: (context) => _reassign(context, _reassignState(loading: true))),
        WidgetbookUseCase(
          name: 'Load error',
          builder: (context) =>
              _reassign(context, _reassignState(loadFailure: const StorageFailure(AppFailureReason.readFaces))),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'F — New person',
      useCases: [
        WidgetbookUseCase(name: 'Empty name', builder: (context) => _newPerson(context, _newPersonState())),
        WidgetbookUseCase(
          name: 'Valid name',
          builder: (context) => _newPerson(context, _newPersonState(name: 'Hannah')),
        ),
        WidgetbookUseCase(
          name: 'Submitting',
          builder: (context) => _newPerson(context, _newPersonState(name: 'Hannah', submitting: true)),
        ),
        WidgetbookUseCase(
          name: 'Create failure',
          builder: (context) => _newPerson(
            context,
            _newPersonState(name: 'Hannah', submitFailure: PeopleFailure(AppFailureReason.createPersonForFace)),
          ),
        ),
        WidgetbookUseCase(name: 'Loading', builder: (context) => _newPerson(context, _newPersonState(loading: true))),
        WidgetbookUseCase(
          name: 'Load error',
          builder: (context) =>
              _newPerson(context, _newPersonState(loadFailure: const StorageFailure(AppFailureReason.readFaces))),
        ),
        WidgetbookUseCase(
          name: 'Compact',
          builder: (context) => _newPerson(context, _newPersonState(name: 'Hannah'), size: const Size(720, 900)),
        ),
      ],
    ),
    WidgetbookComponent(
      name: 'H — Merge',
      useCases: [
        WidgetbookUseCase(
          name: 'None selected',
          builder: (context) =>
              _merge(context, MergeState(loading: false, target: _mergePeople.first, people: _mergePeople)),
        ),
        WidgetbookUseCase(
          name: 'Many people',
          builder: (context) {
            final people = [
              _mergePeople.first,
              for (var index = 0; index < 100; index++)
                PersonSummary(id: 200 + index, name: 'Person $index', isPinned: false),
            ];
            return _merge(context, MergeState(loading: false, target: people.first, people: people));
          },
        ),
        WidgetbookUseCase(
          name: 'Two selected',
          builder: (context) => _merge(
            context,
            MergeState(
              loading: false,
              target: _mergePeople.first,
              people: _mergePeople,
              selectedIds: [_mergePeople[1].id, _mergePeople[2].id],
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Filtered empty',
          builder: (context) => _merge(
            context,
            MergeState(loading: false, target: _mergePeople.first, people: _mergePeople, query: 'zzz'),
          ),
        ),
        WidgetbookUseCase(name: 'Loading', builder: (context) => _merge(context, const MergeState())),
        WidgetbookUseCase(
          name: 'Load error',
          builder: (context) => _merge(
            context,
            const MergeState(loading: false, loadFailure: StorageFailure(AppFailureReason.readPeople)),
          ),
        ),
        WidgetbookUseCase(
          name: 'Submitting',
          builder: (context) => _merge(
            context,
            MergeState(
              loading: false,
              target: _mergePeople.first,
              people: _mergePeople,
              selectedIds: [_mergePeople[1].id, _mergePeople[2].id],
              submitting: true,
            ),
          ),
        ),
        WidgetbookUseCase(
          name: 'Submit failure',
          builder: (context) => _merge(
            context,
            MergeState(
              loading: false,
              target: _mergePeople.first,
              people: _mergePeople,
              selectedIds: [_mergePeople[1].id, _mergePeople[2].id],
              submitFailure: PeopleFailure(AppFailureReason.mergePeople),
            ),
          ),
        ),
      ],
    ),
  ];
}

Future<void> _noopReveal(String absolutePath) async {}
