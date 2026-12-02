import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/sources/sources.dart';
import 'package:phloreto/domain/domain.dart';

void main() {
  late Directory root;
  late ImageFolderSource sut;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('phloreto_folder_');
    sut = ImageFolderSource();

    addTearDown(() async {
      if (await root.exists()) await root.delete(recursive: true);
    });
  });

  Future<void> write(String relativePath) async {
    final file = File('${root.path}/$relativePath');
    await file.parent.create(recursive: true);
    await file.writeAsString('not really an image');
  }

  group('isSupportedImageFile', () {
    test('Given supported image extensions When they are checked Then they are accepted', () {
      expect(ImageFolderSource.isSupportedImageFile('photo.JPG'), isTrue);
      expect(ImageFolderSource.isSupportedImageFile('photo.jpeg'), isTrue);
      expect(ImageFolderSource.isSupportedImageFile('photo.png'), isTrue);
      expect(ImageFolderSource.isSupportedImageFile('photo.webp'), isTrue);
    });

    test('Given unsupported names When they are checked Then they are rejected', () {
      expect(ImageFolderSource.isSupportedImageFile('notes.txt'), isFalse);
      expect(ImageFolderSource.isSupportedImageFile('archive.jpg.zip'), isFalse);
      expect(ImageFolderSource.isSupportedImageFile('.hidden.jpg'), isFalse);
      expect(ImageFolderSource.isSupportedImageFile('no-extension'), isFalse);
    });
  });

  group('read', () {
    test('Given a folder tree When it is read Then supported images are listed with relative paths', () async {
      await write('b.jpg');
      await write('a.png');
      await write('sub/deeper/c.webp');
      await write('notes.txt');
      await write('.hidden.jpg');

      final folder = (await sut.read(root.path)).valueOrNull!;

      expect(folder.recursive, isTrue);
      expect(folder.files.map((file) => file.relativePath), ['a.png', 'b.jpg', 'sub/deeper/c.webp']);
      expect(folder.files.map((file) => file.name), ['a.png', 'b.jpg', 'c.webp']);
      expect(folder.files.first.subdirectory, '');
      expect(folder.files.last.subdirectory, 'sub/deeper');
      expect(folder.files.last.absolutePath, endsWith('sub/deeper/c.webp'));
      expect(folder.files.last.relativePath, isNot(contains(r'\')));
      expect(folder.files.every((file) => file.sizeBytes > 0), isTrue);
      expect(folder.files.every((file) => file.mtimeMs > 0), isTrue);
    });

    test('Given recursive is false When the folder is read Then only top-level images are listed', () async {
      await write('keep.jpg');
      await write('sub/skip.jpg');
      sut = ImageFolderSource(recursive: false);

      final folder = (await sut.read(root.path)).valueOrNull!;

      expect(folder.recursive, isFalse);
      expect(folder.files.map((file) => file.name), ['keep.jpg']);
    });

    test('Given junk directories When the folder is read Then they are pruned', () async {
      await write('keep.jpg');
      await write('.phloreto/phloreto.db');
      await write('.phloreto/thumbs/thumb.jpg');
      await write('node_modules/package/photo.jpg');
      await write('.git/objects/blob.jpg');

      final folder = (await sut.read(root.path)).valueOrNull!;

      expect(folder.files.map((file) => file.name), ['keep.jpg']);
      expect(folder.unreadableDirectories, isEmpty);
    });

    test('Given a missing folder When it is read Then a folder failure is returned', () async {
      final result = await sut.read('${root.path}/definitely-not-here');

      expect(result.failureOrNull, isA<FolderFailure>());
      expect(result.failureOrNull?.reason, AppFailureReason.folderDoesNotExist);
    });

    test('Given a file path When it is read as a folder Then a folder failure is returned', () async {
      await write('photo.jpg');

      final result = await sut.read('${root.path}/photo.jpg');

      expect(result.failureOrNull, isA<FolderFailure>());
      expect(result.failureOrNull?.reason, AppFailureReason.folderDoesNotExist);
    });

    test('Given an unexpected walker failure When the folder is read Then couldNotReadFolder is returned', () async {
      final error = StateError('walker failed');
      sut = ImageFolderSource(walker: (_, {recursive = true}) async => throw error);

      final result = await sut.read(root.path);

      expect(result.failureOrNull, isA<FolderFailure>());
      final failure = result.failureOrNull! as FolderFailure;
      expect(failure.reason, AppFailureReason.couldNotReadFolder);
      expect(failure.cause, same(error));
      expect(failure.stackTrace, isNotNull);
    });

    test('Given an unreadable root When the folder is read Then couldNotReadFolder is returned', () async {
      await write('A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      await _chmod(root.path, '000');
      addTearDown(() => _chmod(root.path, '755'));

      final result = await sut.read(root.path);

      expect(result.failureOrNull, isA<FolderFailure>());
      expect(result.failureOrNull?.reason, AppFailureReason.couldNotReadFolder);
    }, skip: Platform.isWindows);

    test('Given an unreadable subdirectory When the folder is read Then it is skipped and reported', () async {
      await write('keep.jpg');
      await write('locked/hidden.jpg');
      await _chmod('${root.path}/locked', '000');
      addTearDown(() => _chmod('${root.path}/locked', '755'));

      final folder = (await sut.read(root.path)).valueOrNull!;

      expect(folder.files.map((file) => file.name), ['keep.jpg']);
      expect(folder.unreadableDirectories, ['${root.path}/locked']);
    }, skip: Platform.isWindows);
  });
}

Future<void> _chmod(String path, String mode) async {
  final result = await Process.run('chmod', [mode, path]);
  if (result.exitCode != 0) {
    throw StateError('chmod $mode $path failed: ${result.stderr}');
  }
}
