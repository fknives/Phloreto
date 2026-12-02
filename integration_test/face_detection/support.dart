import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detector.dart';
import 'package:phloreto_face_detection/src/recognizer/align_face.dart';
import 'package:phloreto_face_detection/src/recognizer/face_recognizer.dart';

/// Thresholds used by the integration suite.
const FaceDetectorOptions testDetectorOptions = FaceDetectorOptions(minScore: 0.75, nmsThreshold: 0.4);

/// The sample image bundled by the app under `assets/test/`.
const String sampleImageAsset = 'assets/test/Fatal_Error_2020.jpg';

/// Creates a temporary directory that is deleted when the test finishes.
Future<Directory> createTempDirectory() async {
  final directory = await Directory.systemTemp.createTemp('phloreto_integration_');
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}

/// Copies the sample asset into [directory] so `FaceDetector.processFiles` can read it.
Future<File> writeSample(Directory directory, {String name = 'sample.jpg'}) async {
  final data = await rootBundle.load(sampleImageAsset);
  final file = File('${directory.path}/$name');
  await file.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  return file;
}

/// Creates a [FaceDetector] that is disposed when the test finishes.
FaceDetector createDetector({FaceDetectorOptions options = testDetectorOptions, FaceModelProvider? modelProvider}) {
  final detector = FaceDetector(options: options, modelProvider: modelProvider ?? FaceModel.loadDefaultModels);
  addTearDown(detector.dispose);
  return detector;
}

/// Decodes the bundled sample image.
Future<img.Image> loadSampleImage() async {
  final data = await rootBundle.load(sampleImageAsset);
  final image = img.decodeImage(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
  if (image == null) {
    fail('Could not decode the sample image.');
  }
  return image;
}

/// Loads the real YuNet model wrapped in a detector.
Future<YunetDetector> loadYunetDetector() async {
  final data = await rootBundle.load(yunetAsset);
  return YunetDetector.init(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
}

/// Loads the real SFace model.
Future<FaceRecognizer> loadFaceRecognizer() async {
  final data = await rootBundle.load(sfaceAsset);
  return FaceRecognizer.init(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
}

/// Detects the first face in [image] and returns its aligned crop.
Future<img.Image> firstAlignedCrop(YunetDetector detector, img.Image image) async {
  final result = await detector.detect(image);
  expect(result.faces, isNotEmpty);
  return alignFace(image, result.faces.first);
}

/// L2 norm of [vector].
double norm(Float32List vector) {
  var sum = 0.0;
  for (final value in vector) {
    sum += value * value;
  }
  return math.sqrt(sum);
}

/// Intersection-over-union of two rectangles, used by the NMS test.
double intersectionOverUnion(Rect a, Rect b) {
  final intersection = a.intersect(b);
  if (intersection.width <= 0 || intersection.height <= 0) return 0;

  final intersectionArea = intersection.width * intersection.height;
  final unionArea = a.width * a.height + b.width * b.height - intersectionArea;
  return unionArea <= 0 ? 0 : intersectionArea / unionArea;
}
