import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto/data/sources/image_folder/image_dimensions/file_helpers.dart';
import 'package:phloreto/data/sources/sources.dart';

import '../../../../support/photos_fixtures.dart';

void main() {
  group('readFile', () {
    test('Given bundled JPEG fixtures When their metadata is read Then the dimensions are returned', () {
      expect(
        FileHelpers.readFile(
          fixtureImagePath('A_Dal_2019_Fatal_Error_2019-02-16.jpg'),
          prefixBytes: ImageDimensionsReader.defaultPrefixBytes,
        ),
        _aDimensions,
      );
      expect(
        FileHelpers.readFile(
          fixtureImagePath('Fatal_Error_es_Beck_Zoli.jpg'),
          prefixBytes: ImageDimensionsReader.defaultPrefixBytes,
        ),
        _smallerDimensions,
      );
      expect(
        FileHelpers.readFile(
          fixtureImagePath('Fatal_Error_2020.jpg'),
          prefixBytes: ImageDimensionsReader.defaultPrefixBytes,
        ),
        _bDimensions,
      );
    });

    test('Given generated PNG and WebP files When their metadata is read Then the dimensions are returned', () async {
      final directory = await Directory.systemTemp.createTemp('phloreto_formats_');
      addTearDown(() => directory.delete(recursive: true));

      final png = File('${directory.path}/sample.png')
        ..writeAsBytesSync(img.encodePng(img.Image(width: 87, height: 66)));
      final webp = File('${directory.path}/sample.webp')
        ..writeAsBytesSync(img.encodeWebP(img.Image(width: 200, height: 300)));

      expect(
        FileHelpers.readFile(png.path, prefixBytes: ImageDimensionsReader.defaultPrefixBytes),
        const ImageDimensions(width: 87, height: 66),
      );
      expect(
        FileHelpers.readFile(webp.path, prefixBytes: ImageDimensionsReader.defaultPrefixBytes),
        const ImageDimensions(width: 200, height: 300),
      );
    });

    test('Given a rotated EXIF JPEG When its metadata is read Then the axes are swapped', () async {
      final directory = await Directory.systemTemp.createTemp('phloreto_exif_');
      addTearDown(() => directory.delete(recursive: true));

      final image = img.Image(width: 200, height: 100);
      image.exif.imageIfd.orientation = 6;
      final file = File('${directory.path}/portrait.jpg');
      await file.writeAsBytes(img.encodeJpg(image));

      expect(
        FileHelpers.readFile(file.path, prefixBytes: ImageDimensionsReader.defaultPrefixBytes),
        const ImageDimensions(width: 100, height: 200),
      );
    });

    test('Given a malformed file When its metadata is read Then no dimensions are returned', () async {
      final directory = await Directory.systemTemp.createTemp('phloreto_bad_');
      addTearDown(() => directory.delete(recursive: true));

      final file = File('${directory.path}/not-an-image.jpg');
      await file.writeAsString('not really an image');

      expect(FileHelpers.readFile(file.path, prefixBytes: ImageDimensionsReader.defaultPrefixBytes), isNull);
    });
  });

  group('read', () {
    test(
      'Given image files When they are batch read Then present files are returned and missing files are skipped',
      () async {
        final aPath = fixtureImagePath('A_Dal_2019_Fatal_Error_2019-02-16.jpg');
        final smallerPath = fixtureImagePath('Fatal_Error_es_Beck_Zoli.jpg');
        final dimensions = await const ImageDimensionsReader().read([
          _imageFile(aPath),
          _imageFile(smallerPath),
          _imageFile('test/fixtures/does-not-exist.jpg'),
        ]);

        expect(dimensions, {aPath: _aDimensions, smallerPath: _smallerDimensions});
      },
    );

    test('Given more files than the progress step When read Then progress is reported in batches', () async {
      final aPath = fixtureImagePath('A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      final progress = <(int, int)>[];

      await const ImageDimensionsReader().read([
        for (var index = 0; index < 11; index++) _imageFile(aPath),
      ], onProgress: (completed, total) => progress.add((completed, total)));

      expect(progress, [(10, 11), (11, 11)]);
    });
  });
}

const _aDimensions = ImageDimensions(width: 1920, height: 1280);
const _smallerDimensions = ImageDimensions(width: 1280, height: 960);
const _bDimensions = ImageDimensions(width: 1829, height: 1236);

ImageFile _imageFile(String path) {
  final separator = path.lastIndexOf('/');
  return ImageFile(
    absolutePath: path,
    relativePath: path,
    name: separator < 0 ? path : path.substring(separator + 1),
    subdirectory: separator < 0 ? '' : path.substring(0, separator),
    sizeBytes: 0,
    mtimeMs: 0,
  );
}
