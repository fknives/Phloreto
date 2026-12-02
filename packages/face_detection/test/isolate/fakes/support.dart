import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/detector/yunet_detected_face.dart';
import 'package:phloreto_face_detection/src/isolate/worker_commands.dart';
import 'package:phloreto_face_detection/src/recognizer/align_face.dart' show kFaceAlignmentTemplate;

export 'fake_detector.dart';
export 'fake_recognizer.dart';

YunetDetectedFace faceAt(double dx) {
  return YunetDetectedFace(
    box: Rect.fromLTWH(38 + dx, 51, 36, 42),
    score: 0.9,
    leftEye: kFaceAlignmentTemplate[0] + Offset(dx, 0),
    rightEye: kFaceAlignmentTemplate[1] + Offset(dx, 0),
    noseTip: kFaceAlignmentTemplate[2] + Offset(dx, 0),
    mouthLeft: kFaceAlignmentTemplate[3] + Offset(dx, 0),
    mouthRight: kFaceAlignmentTemplate[4] + Offset(dx, 0),
  );
}

YunetDetectedFace degenerateFace() {
  const point = Offset(10, 10);
  return YunetDetectedFace(
    box: const Rect.fromLTWH(10, 10, 1, 1),
    score: 0.9,
    leftEye: point,
    rightEye: point,
    noseTip: point,
    mouthLeft: point,
    mouthRight: point,
  );
}

Future<File> writeTestImage() async {
  final temp = await Directory.systemTemp.createTemp('phloreto_face_skip_');
  final file = File('${temp.path}/face.jpg');
  await file.writeAsBytes(img.encodeJpg(img.Image(width: 400, height: 400)));
  return file;
}

WorkerCommand initCommand({double minScore = 0.7, double nmsThreshold = 0.4}) {
  return WorkerCommand.init(
    detectionModel: Uint8List(0),
    recognitionModel: Uint8List(0),
    minScore: minScore,
    nmsThreshold: nmsThreshold,
  );
}
