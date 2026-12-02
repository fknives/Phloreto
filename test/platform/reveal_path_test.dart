import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/platform/reveal_path.dart';

void main() {
  group('windowsRevealArguments', () {
    test('Given a mixed Windows path When explorer arguments are built Then slashes are normalized', () {
      expect(windowsRevealArguments(r'C:\Users\me\Pictures/sub/A_Dal_2019_Fatal_Error_2019-02-16.jpg'), [
        '/select,',
        r'C:\Users\me\Pictures\sub\A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      ]);
    });

    test('Given a native Windows path When explorer arguments are built Then the path is unchanged', () {
      expect(windowsRevealArguments(r'C:\Users\me\A_Dal_2019_Fatal_Error_2019-02-16.jpg'), [
        '/select,',
        r'C:\Users\me\A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      ]);
    });

    test('Given a path with spaces and commas When explorer arguments are built Then they are preserved', () {
      expect(windowsRevealArguments(r'C:\a b\c,d.jpg'), ['/select,', r'C:\a b\c,d.jpg']);
    });

    test('Given a forward-slash UNC path When explorer arguments are built Then it becomes a native UNC path', () {
      expect(windowsRevealArguments('//server/share/A_Dal_2019_Fatal_Error_2019-02-16.jpg'), [
        '/select,',
        r'\\server\share\A_Dal_2019_Fatal_Error_2019-02-16.jpg',
      ]);
    });
  });
}
