import '../models/image_order.dart';
import '../models/library_image.dart';
import '../models/person_summary.dart';
import '../result.dart';

abstract interface class PeopleRepository {
  /// Watches the people grid, emitting again when people, faces or images change.
  Stream<AppResult<List<PersonSummary>>> watch();

  Stream<AppResult<PersonSummary?>> watchPerson(int personId);

  /// Lists the target image plus its immediate neighbours for a person, in [order].
  Future<AppResult<List<LibraryImage>>> imageNeighboursFor(
    int personId,
    String relativePath, {
    ImageOrder order = ImageOrder.name,
  });

  Stream<AppResult<List<LibraryImage>>> watchImagesForPerson(int personId, {ImageOrder order = ImageOrder.name});

  Future<AppResult<void>> rename(int personId, String? name);

  Future<AppResult<void>> setPinned(int personId, bool pinned);

  Future<AppResult<void>> setAvatar(int personId, int? faceId);

  Future<AppResult<void>> assignFace({required int faceId, required int personId});

  Future<AppResult<void>> merge({required Iterable<int> sourcePersonIds, required int targetPersonId});

  Future<AppResult<PersonSummary>> createPersonForFace({required int faceId, required String name});
}
