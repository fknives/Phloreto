import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:phloreto/domain/domain.dart';

const fixtureADal = 'A_Dal_2019_Fatal_Error_2019-02-16.jpg';
const fixtureFatalError = 'Fatal_Error_2020.jpg';
const fixtureBeckZoli = 'Fatal_Error_es_Beck_Zoli.jpg';
const fixtureRimocz = 'Rimocz_Zsola_Fatal_Error.jpg';
const fixtureFace1 = 'Fatal_Error_2020.face1.jpg';
const fixtureFace2 = 'Fatal_Error_2020.face2.jpg';
const fixtureFace3 = 'Fatal_Error_2020.face3.jpg';

const photosSnapshot = LibrarySnapshot(
  folderPath: 'test/fixtures',
  images: [
    LibraryImage(
      relativePath: fixtureADal,
      name: fixtureADal,
      subdirectory: '',
      sizeBytes: 1200,
      mtimeMs: 6,
      width: 1200,
      height: 800,
      faceCount: 3,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: fixtureFatalError,
      name: fixtureFatalError,
      subdirectory: '',
      sizeBytes: 1400,
      mtimeMs: 5,
      width: 800,
      height: 1200,
      faceCount: 6,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: fixtureBeckZoli,
      name: fixtureBeckZoli,
      subdirectory: '',
      sizeBytes: 900,
      mtimeMs: 4,
      width: 1200,
      height: 800,
    ),
    LibraryImage(
      relativePath: fixtureRimocz,
      name: fixtureRimocz,
      subdirectory: '',
      sizeBytes: 1300,
      mtimeMs: 3,
      width: 900,
      height: 1200,
      faceCount: 1,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: fixtureFace1,
      name: fixtureFace1,
      subdirectory: '',
      sizeBytes: 1500,
      mtimeMs: 2,
      width: 1200,
      height: 900,
      outcome: ImageProcessed(),
    ),
    LibraryImage(
      relativePath: fixtureFace2,
      name: fixtureFace2,
      subdirectory: '',
      sizeBytes: 1000,
      mtimeMs: 1,
      width: 1000,
      height: 1000,
      outcome: ImageFailed('Could not read image.'),
    ),
  ],
  unreadableDirectories: [],
  missingCount: 4,
  pendingScanPaths: [fixtureBeckZoli],
);

const emptyPhotosSnapshot = LibrarySnapshot(
  folderPath: 'test/fixtures',
  images: [],
  unreadableDirectories: [],
  missingCount: 0,
  pendingScanPaths: [],
);

String fixtureImagePath(String relativePath) => 'test/fixtures/$relativePath';

ImageProvider fixtureImage(String relativePath) => FileImage(File(fixtureImagePath(relativePath)));

List<ImageProvider> photoPrecacheProviders({required int width}) {
  return [
    for (final name in [fixtureADal, fixtureFatalError, fixtureBeckZoli, fixtureRimocz, fixtureFace1, fixtureFace2])
      ResizeImage.resizeIfNeeded(width, null, fixtureImage(name)),
  ];
}
