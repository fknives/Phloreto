import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phloreto/data/mappers.dart';
import 'package:phloreto/data/recognition_pipeline.dart';
import 'package:phloreto/domain/domain.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

void main() {
  late Directory folder;
  late Storage storage;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('phloreto_recognition_pipeline_');
    storage = await Storage.open(
      folderPath: folder.path,
      pipeline: recognitionPipeline,
      recognition: _config.toStorage(),
    );

    addTearDown(() async {
      await storage.close();
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    });
  });

  test('Given the app pipeline When storage opens Then the pipeline identity is persisted', () {
    expect(Directory('${folder.path}/.phloreto').existsSync(), isTrue);
    expect(storage.settings.pipeline, recognitionPipeline);
  });

  test('Given the app recognition config When storage opens Then the settings round-trip', () {
    expect(storage.settings.recognition.toDomain(), _config);
  });
}

const _config = RecognitionConfig(minScore: 0.61, nmsThreshold: 0.42, maxDistance: 0.63, minFaces: 4);
