import 'package:flutter/cupertino.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';

class OrtEnvHelper {
  static bool _ready = false;

  static void init() {
    if (_ready) return;
    OrtEnv.instance.init();
    debugPrint('[OrtEnv] ONNX Runtime ${OrtEnv.version}');
    _ready = true;
  }

  static void release() {
    if (!_ready) return;
    OrtEnv.instance.release();
    _ready = false;
    debugPrint('[OrtEnv] ONNX Runtime Release');
  }
}
