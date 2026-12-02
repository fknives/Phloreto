import '../models/image_details.dart';
import '../result.dart';

abstract interface class ImageRepository {
  Stream<AppResult<List<FaceDetails>>> watchFaces(String relativePath);
}
