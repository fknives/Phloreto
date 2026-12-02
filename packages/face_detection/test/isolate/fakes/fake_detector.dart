import 'dart:ui';

import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/detector/yunet_detected_face.dart';
import 'package:phloreto_face_detection/src/detector/yunet_detector.dart';
import 'package:phloreto_face_detection/src/isolate/face_detection_background.dart';

class FakeDetector implements YunetDetector {
  FakeDetector(this.faces, {this.onDispose});

  final List<YunetDetectedFace> faces;
  final void Function()? onDispose;

  @override
  Future<YunetDetectedFaceResult> detect(img.Image image) async {
    return YunetDetectedFaceResult(faces: faces, imageSize: Size(image.width.toDouble(), image.height.toDouble()));
  }

  @override
  Future<void> dispose() async => onDispose?.call();

  static DetectorFactory returning(List<YunetDetectedFace> faces, {void Function()? onDispose}) {
    return (modelBytes, {required scoreThreshold, required nmsThreshold}) => FakeDetector(faces, onDispose: onDispose);
  }
}
