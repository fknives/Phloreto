import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/platform/file_image_resolver.dart';

void main() {
  late FileImageResolver sut;

  setUp(() {
    sut = FileImageResolver(folderPath: () => '/photos');
  });

  test('Given a relative path When it is resolved Then it is joined under the folder', () {
    final image = sut.resolve('DCIM/A_Dal_2019_Fatal_Error_2019-02-16.jpg') as FileImage;

    expect(image.file.path, '/photos/DCIM/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
  });

  test('Given a folder ending in a slash When a path is resolved Then the separator is not doubled', () {
    sut = FileImageResolver(folderPath: () => '/photos/');

    final image = sut.resolve('A_Dal_2019_Fatal_Error_2019-02-16.jpg') as FileImage;

    expect(image.file.path, '/photos/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
  });

  test('Given a folder ending in a backslash When a path is resolved Then the separator is not doubled', () {
    sut = FileImageResolver(folderPath: () => r'C:\photos\');

    final image = sut.resolve('A_Dal_2019_Fatal_Error_2019-02-16.jpg') as FileImage;

    expect(image.file.path, r'C:\photos\A_Dal_2019_Fatal_Error_2019-02-16.jpg');
  });

  group('live folder', () {
    test('Given a changing folder When paths are resolved Then the latest folder is used', () {
      var folderPath = '/first';
      sut = FileImageResolver(folderPath: () => folderPath);

      final first = sut.resolve('A_Dal_2019_Fatal_Error_2019-02-16.jpg') as FileImage;
      folderPath = '/second';
      final second = sut.resolve('A_Dal_2019_Fatal_Error_2019-02-16.jpg') as FileImage;

      expect(first.file.path, '/first/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
      expect(second.file.path, '/second/A_Dal_2019_Fatal_Error_2019-02-16.jpg');
    });
  });
}
