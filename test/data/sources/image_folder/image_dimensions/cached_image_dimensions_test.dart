import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/sources/sources.dart';

import '../../../../support/fake_dimensions_reader.dart';

void main() {
  late FakeDimensionsReader reader;
  late CachedImageDimensionsReader sut;
  late ImageFile file;

  setUp(() {
    reader = FakeDimensionsReader({'/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg': _dimensions});
    sut = CachedImageDimensionsReader(reader);
    file = _file('A_Dal_2019_Fatal_Error_2019-02-16.jpg');
  });

  group('read', () {
    test('Given a cached file When it is read twice Then the source is called once', () async {
      expect(await sut.read([file]), {'A_Dal_2019_Fatal_Error_2019-02-16.jpg': _dimensions});
      expect(await sut.read([file]), {'A_Dal_2019_Fatal_Error_2019-02-16.jpg': _dimensions});

      expect(reader.callCount, 1);
      expect(sut.lookup(file), _dimensions);
    });

    test('Given a changed file stamp When it is read Then the source is called again', () async {
      await sut.read([_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg', sizeBytes: 100)]);
      await sut.read([_file('A_Dal_2019_Fatal_Error_2019-02-16.jpg', sizeBytes: 200)]);

      expect(reader.callCount, 2);
    });

    test('Given invalid dimensions When the file is read Then nothing is cached', () async {
      reader.dimensions['/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg'] = const ImageDimensions(width: 0, height: 0);

      expect(await sut.read([file]), isEmpty);
      expect(sut.lookup(file), isNull);
    });

    test('Given cached files When read with progress Then only the misses are reported', () async {
      await sut.read([file]);
      reader.progressCalls.clear();
      final other = _file('other.jpg');
      final progress = <(int, int)>[];

      await sut.read([file, other], onProgress: (completed, total) => progress.add((completed, total)));

      expect(reader.calls.last, ['/photos/other.jpg']);
      expect(progress, [(1, 1)]);
    });
  });

  group('clear', () {
    test('Given a populated cache When it is cleared Then the next read goes through the source', () async {
      await sut.read([file]);
      sut.clear();

      expect(sut.lookup(file), isNull);

      await sut.read([file]);
      expect(reader.callCount, 2);
    });
  });
}

const _dimensions = ImageDimensions(width: 400, height: 800);

ImageFile _file(String relativePath, {int sizeBytes = 100, int mtimeMs = 1}) {
  return ImageFile(
    absolutePath: '/photos/$relativePath',
    relativePath: relativePath,
    name: relativePath,
    subdirectory: '',
    sizeBytes: sizeBytes,
    mtimeMs: mtimeMs,
  );
}
