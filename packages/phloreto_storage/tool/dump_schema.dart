import 'dart:io';

import 'package:phloreto_storage/phloreto_storage.dart';
import 'package:phloreto_storage/src/constants.dart';
import 'package:phloreto_storage/src/storage_database.dart';

Future<void> main() async {
  final tempDirectory = Directory.systemTemp.createTempSync('phloreto_storage_schema_');
  StorageDatabase? database;

  try {
    database = StorageDatabase.open(folderPath: tempDirectory.path);
    await database.initialize(
      pipeline: const PipelineIdentity(
        detectorModel: 'yunet_2023mar',
        detectorVersion: 'snapshot',
        recognizerModel: 'sface_2021dec',
        recognizerVersion: 'snapshot',
        embeddingDim: 128,
        alignVersion: 1,
      ),
      recognition: const RecognitionSettings(minScore: 0.75, nmsThreshold: 0.4, maxDistance: 0.5, minFaces: 3),
      clusterAlgorithm: defaultClusterAlgorithm,
    );

    final rows = await database.customSelect('''
SELECT type, name, sql
FROM sqlite_master
WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'
ORDER BY CASE type WHEN 'table' THEN 0 ELSE 1 END, name
''').get();

    final buffer = StringBuffer()
      ..writeln('-- Phloreto storage schema snapshot.')
      ..writeln('--')
      ..writeln('-- Generated from the Drift schema. Do not edit by hand;')
      ..writeln('-- run: dart run tool/dump_schema.dart')
      ..writeln();

    for (final row in rows) {
      buffer
        ..writeln('${row.read<String>('sql')};')
        ..writeln();
    }

    final output = File('schema/current.sql');
    output.parent.createSync(recursive: true);
    output.writeAsStringSync(buffer.toString());
    stdout.writeln('Wrote ${output.path}');
  } finally {
    await database?.close();
    tempDirectory.deleteSync(recursive: true);
  }
}
