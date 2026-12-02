import 'dart:async';

import 'package:phloreto_face_detection/face_detection.dart';

class FakeDetector implements FaceDetector {
  FakeDetector([this.events = const []]);

  List<ScanEvent> events;
  Stream<ScanEvent>? eventStream;
  Object? processError;
  Object? cancelError;
  List<String>? paths;
  final List<int> cancelledScanIds = [];
  int processCalls = 0;
  int disposeCalls = 0;
  bool disposed = false;
  int _nextScanId = 1;

  @override
  ScanResult processFiles(List<String> paths) {
    processCalls++;
    this.paths = paths;
    final error = processError;
    if (error != null) throw error;
    return ScanResult(id: _nextScanId++, events: eventStream ?? Stream.fromIterable(events));
  }

  @override
  Future<void> cancelScan(int requestId) async {
    cancelledScanIds.add(requestId);
    final error = cancelError;
    if (error != null) throw error;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    disposed = true;
  }
}
