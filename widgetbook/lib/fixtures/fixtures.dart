import 'package:flutter/material.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto/features/library/library_cubit.dart';
import 'package:phloreto/platform/folder_picker.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

const mockPhoto = 'assets/mock/Fatal_Error_2020.jpg';
const mockFace1 = 'assets/mock/Fatal_Error_2020.face1.jpg';
const mockFace2 = 'assets/mock/Fatal_Error_2020.face2.jpg';
const mockFace3 = 'assets/mock/Fatal_Error_2020.face3.jpg';

class MockImageResolver implements ImageResolver {
  const MockImageResolver();

  @override
  ImageProvider resolve(String relativePath) {
    final name = relativePath.split('/').last;
    return AssetImage('assets/mock/$name');
  }
}

class MockPerson {
  const MockPerson({required this.name, required this.avatar, this.isPinned = false});

  final String name;
  final String avatar;
  final bool isPinned;
}

const mockPeople = [
  MockPerson(name: 'Alice', avatar: mockFace3, isPinned: true),
  MockPerson(name: 'Bob', avatar: mockFace2),
  MockPerson(name: 'Carol', avatar: mockFace1),
  MockPerson(name: 'Dave', avatar: mockFace1),
  MockPerson(name: 'Erin', avatar: mockFace2),
  MockPerson(name: 'Frank', avatar: mockFace3),
];

List<PersonSummary> mockPersonSummaries() => [
  for (final (index, person) in mockPeople.indexed)
    PersonSummary(
      id: index + 1,
      name: person.name,
      isPinned: person.isPinned,
      avatar: PersonAvatar(
        faceId: index + 1,
        relativePath: person.avatar,
        box: const ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
        imageWidth: 366,
        imageHeight: 366,
      ),
    ),
  PersonSummary(
    id: 99,
    name: null,
    isPinned: false,
    avatar: const PersonAvatar(
      faceId: 99,
      relativePath: mockFace1,
      box: ImageBox(x1: 0, y1: 0, x2: 366, y2: 366),
      imageWidth: 366,
      imageHeight: 366,
    ),
  ),
  const PersonSummary(id: 100, name: 'Grace', isPinned: false),
];

const mockPhotosSnapshot = LibrarySnapshot(
  folderPath: '/Pictures',
  images: [
    LibraryImage(
      relativePath: 'Fatal_Error_2020.jpg',
      name: 'Fatal_Error_2020.jpg',
      subdirectory: '',
      sizeBytes: 358118,
      mtimeMs: 1,
      width: 1829,
      height: 1236,
      faceCount: 3,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: 'Fatal_Error_2020.face1.jpg',
      name: 'Fatal_Error_2020.face1.jpg',
      subdirectory: '',
      sizeBytes: 45521,
      mtimeMs: 2,
      width: 366,
      height: 366,
      faceCount: 1,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: 'Fatal_Error_2020.face2.jpg',
      name: 'Fatal_Error_2020.face2.jpg',
      subdirectory: '',
      sizeBytes: 56057,
      mtimeMs: 3,
      width: 366,
      height: 366,
      faceCount: 1,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: 'Fatal_Error_2020.face3.jpg',
      name: 'Fatal_Error_2020.face3.jpg',
      subdirectory: '',
      sizeBytes: 45492,
      mtimeMs: 4,
      width: 366,
      height: 366,
      faceCount: 1,
      outcome: ImageProcessed(),
    ),
  ],
  unreadableDirectories: [],
  missingCount: 0,
  pendingScanPaths: [],
);

const mockEmptyPhotosSnapshot = LibrarySnapshot(
  folderPath: '/Pictures',
  images: [],
  unreadableDirectories: [],
  missingCount: 0,
  pendingScanPaths: [],
);

/// A real [LibraryCubit] seeded with a review state.
///
/// Previews keep the real screen; only the cubit's initial state is replaced.
class PreviewLibraryCubit extends LibraryCubit {
  PreviewLibraryCubit(LibraryState initial)
    : super(const PreviewLibraryRepository(null), const _PreviewFolderPicker()) {
    emit(initial);
  }

  @override
  Future<void> pick({String? confirmButtonText}) async {}

  @override
  Future<void> retry({String? confirmButtonText}) async {}
}

class _PreviewFolderPicker implements FolderPicker {
  const _PreviewFolderPicker();

  @override
  Future<String?> pick({String? confirmButtonText}) async => null;
}

class PreviewLibraryRepository implements LibraryRepository {
  const PreviewLibraryRepository(this._snapshot);

  final LibrarySnapshot? _snapshot;

  @override
  LibrarySnapshot? get snapshot => _snapshot;

  @override
  Stream<LibrarySnapshot?> get updates => const Stream.empty();

  @override
  Future<AppResult<LibrarySnapshot>> open(String folderPath, {LibraryOpenProgressCallback? onProgress}) async {
    final snapshot = _snapshot;
    return snapshot == null ? const Err(FolderFailure(AppFailureReason.couldNotReadFolder)) : Ok(snapshot);
  }

  @override
  Future<AppResult<LibrarySnapshot>> refresh() async {
    final snapshot = _snapshot;
    return snapshot == null ? const Err(FolderFailure(AppFailureReason.couldNotReadFolder)) : Ok(snapshot);
  }

  @override
  Future<AppResult<void>> close() async => const Ok<void, AppFailure>(null);

  @override
  Future<void> dispose() async {}
}
