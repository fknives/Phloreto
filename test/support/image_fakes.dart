import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

import 'photos_fixtures.dart';

/// Image resolver double shared by app tests.
///
/// By default it resolves the requested path to a real file under `test/fixtures`.
/// Use [FakeImageResolver.transparent] when a test only needs a non-null provider.
class FakeImageResolver implements ImageResolver {
  const FakeImageResolver() : _transparent = false, _provider = null;
  const FakeImageResolver.transparent() : _transparent = true, _provider = null;
  const FakeImageResolver.fixed(ImageProvider provider) : _transparent = false, _provider = provider;

  final bool _transparent;
  final ImageProvider? _provider;

  @override
  ImageProvider resolve(String relativePath) =>
      _provider ?? (_transparent ? _transparentImage : fixtureImage(relativePath));
}

final ImageProvider _transparentImage = MemoryImage(
  Uint8List.fromList(const [
    0x89,
    0x50,
    0x4e,
    0x47,
    0x0d,
    0x0a,
    0x1a,
    0x0a,
    0x00,
    0x00,
    0x00,
    0x0d,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1f,
    0x15,
    0xc4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0a,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9c,
    0x63,
    0x00,
    0x01,
    0x00,
    0x00,
    0x05,
    0x00,
    0x01,
    0x0d,
    0x0a,
    0x2d,
    0xb4,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4e,
    0x44,
    0xae,
    0x42,
    0x60,
    0x82,
  ]),
);

/// Configurable [ImageRepository] double shared by app tests.
class FakeImageRepository implements ImageRepository {
  FakeImageRepository({List<FaceDetails>? faces, AppResult<List<FaceDetails>>? result, this.never = false})
    : result = result ?? Ok(faces ?? const []);

  AppResult<List<FaceDetails>> result;
  bool never;
  int watchCalls = 0;

  final StreamController<AppResult<List<FaceDetails>>> updates =
      StreamController<AppResult<List<FaceDetails>>>.broadcast();

  @override
  Stream<AppResult<List<FaceDetails>>> watchFaces(String relativePath) async* {
    watchCalls++;
    if (never) return;
    yield result;
    yield* updates.stream;
  }

  void emit(AppResult<List<FaceDetails>> value) {
    result = value;
    updates.add(value);
  }

  Future<void> dispose() => updates.close();
}
