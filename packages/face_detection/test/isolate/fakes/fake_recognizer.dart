import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:phloreto_face_detection/src/isolate/face_detection_background.dart';
import 'package:phloreto_face_detection/src/model_constants.dart';
import 'package:phloreto_face_detection/src/recognizer/face_not_embeddable_error.dart';
import 'package:phloreto_face_detection/src/recognizer/face_recognizer.dart';

class FakeRecognizer implements FaceRecognizer {
  FakeRecognizer({this.failFirst = false, this.onDispose});

  final bool failFirst;
  final void Function()? onDispose;
  var _calls = 0;

  @override
  Future<Float32List> recognize(img.Image image) async {
    _calls++;
    if (failFirst && _calls == 1) {
      throw const FaceEmbeddingException('cannot embed this face');
    }

    return Float32List(sfaceEmbeddingSize)..[0] = 1;
  }

  @override
  Future<void> dispose() async => onDispose?.call();

  static RecognizerFactory returning({bool failFirst = false, void Function()? onDispose}) {
    return (modelBytes) => FakeRecognizer(failFirst: failFirst, onDispose: onDispose);
  }
}
