import 'package:phloreto/data/sources/image_folder/image_dimensions/image_dimensions_source.dart';
import 'package:phloreto/data/sources/image_folder/image_dimensions/model.dart';
import 'package:phloreto/data/sources/image_folder/image_folder.dart';

class FakeDimensionsReader extends ImageDimensionsReader {
  FakeDimensionsReader([Map<String, ImageDimensions>? dimensions]) : dimensions = dimensions ?? {};

  final Map<String, ImageDimensions> dimensions;
  final List<List<String>> calls = [];
  final List<(int, int)> progressCalls = [];

  int get callCount => calls.length;

  @override
  Future<Map<String, ImageDimensions>> read(
    Iterable<ImageFile> files, {
    void Function(int completed, int total)? onProgress,
  }) async {
    final list = files.toList(growable: false);
    calls.add([for (final file in list) file.absolutePath]);
    final result = {
      for (final file in list)
        if (dimensions[file.absolutePath] != null) file.relativePath: dimensions[file.absolutePath]!,
    };
    if (onProgress != null) {
      progressCalls.add((list.length, list.length));
      onProgress(list.length, list.length);
    }
    return result;
  }
}
