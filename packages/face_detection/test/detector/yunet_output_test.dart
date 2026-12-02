import 'package:flutter_test/flutter_test.dart';
import 'package:onnxruntime_v2/onnxruntime_v2.dart';
import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_face_detection/src/detector/yunet_output.dart';

void main() {
  test('Given YuNet named tensors Then levels are ordered from fine to coarse', () {
    final cls8 = _FakeTensor.rows(16);
    final cls16 = _FakeTensor.rows(4);
    final cls32 = _FakeTensor.rows(1);
    final outputs = <OrtValue?>[
      cls8,
      cls16,
      cls32,
      _FakeTensor.rows(16),
      _FakeTensor.rows(4),
      _FakeTensor.rows(1),
      _FakeTensor.rows(16, channels: 4),
      _FakeTensor.rows(4, channels: 4),
      _FakeTensor.rows(1, channels: 4),
      _FakeTensor.rows(16, channels: 10),
      _FakeTensor.rows(4, channels: 10),
      _FakeTensor.rows(1, channels: 10),
    ];
    final names = [
      'cls_8',
      'cls_16',
      'cls_32',
      'obj_8',
      'obj_16',
      'obj_32',
      'bbox_8',
      'bbox_16',
      'bbox_32',
      'kps_8',
      'kps_16',
      'kps_32',
    ];

    final output = YunetOutput.fromRaw(outputs, outputNames: names, inputSize: 32);

    expect(output.levels.map((level) => level.stride), [8, 16, 32]);
    expect(output.levels.map((level) => level.gridWidth), [4, 2, 1]);
    expect(output.levels.map((level) => level.totalAnchors), [16, 4, 1]);
    expect(output.levels.first.scores, hasLength(16));
    expect(output.levels.first.scores, everyElement(0.5));
  });

  test('Given a missing head Then parsing is rejected', () {
    final outputs = <OrtValue?>[
      _FakeTensor.rows(16),
      _FakeTensor.rows(4),
      _FakeTensor.rows(1),
      _FakeTensor.rows(16),
      _FakeTensor.rows(4),
      _FakeTensor.rows(1),
      _FakeTensor.rows(16, channels: 4),
      _FakeTensor.rows(4, channels: 4),
      _FakeTensor.rows(1, channels: 4),
      _FakeTensor.rows(16, channels: 10),
      _FakeTensor.rows(4, channels: 10),
      // kps_32 missing
    ];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection)),
    );
  });

  test('Given an anchor count that does not match the grid Then parsing is rejected', () {
    final outputs = <OrtValue?>[
      _FakeTensor.rows(15), // expected 16 for a 4x4 grid
      _FakeTensor.rows(4),
      _FakeTensor.rows(1),
      _FakeTensor.rows(16),
      _FakeTensor.rows(4),
      _FakeTensor.rows(1),
      _FakeTensor.rows(16, channels: 4),
      _FakeTensor.rows(4, channels: 4),
      _FakeTensor.rows(1, channels: 4),
      _FakeTensor.rows(16, channels: 10),
      _FakeTensor.rows(4, channels: 10),
      _FakeTensor.rows(1, channels: 10),
    ];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection)),
    );
  });

  test('Given an input size not divisible by the stride Then parsing is rejected', () {
    expect(
      () => YunetOutput.fromRaw(_validOutputs(size: 1), outputNames: _names, inputSize: 10),
      throwsA(isA<FaceProcessingException>().having((error) => error.code, 'code', FaceProcessingErrorCode.detection)),
    );
  });

  test('Given a different number of tensors and names Then parsing is rejected', () {
    final outputs = <OrtValue?>[..._validOutputs(size: 1), _FakeTensor.rows(1)];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(
        isA<FaceProcessingException>()
            .having((error) => error.code, 'code', FaceProcessingErrorCode.detection)
            .having((error) => error.message, 'message', contains('output names')),
      ),
    );
  });

  test('Given a non-tensor output Then parsing is rejected', () {
    final outputs = <OrtValue?>[null, ..._validOutputs(size: 16).skip(1)];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(isA<FaceProcessingException>().having((error) => error.message, 'message', contains('is not a tensor'))),
    );
  });

  test('Given a non-numeric output Then parsing is rejected', () {
    final outputs = <OrtValue?>[_FakeTensor.invalid(), ..._validOutputs(size: 16).skip(1)];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(isA<FaceProcessingException>().having((error) => error.message, 'message', contains('numeric rows'))),
    );
  });

  test('Given an unreadable output Then parsing is rejected', () {
    final outputs = <OrtValue?>[_ThrowingTensor(), ..._validOutputs(size: 16).skip(1)];

    expect(
      () => YunetOutput.fromRaw(outputs, outputNames: _names, inputSize: 32),
      throwsA(isA<FaceProcessingException>().having((error) => error.message, 'message', contains('Could not read'))),
    );
  });
}

const _names = [
  'cls_8',
  'cls_16',
  'cls_32',
  'obj_8',
  'obj_16',
  'obj_32',
  'bbox_8',
  'bbox_16',
  'bbox_32',
  'kps_8',
  'kps_16',
  'kps_32',
];

List<OrtValue?> _validOutputs({required int size}) {
  return [
    _FakeTensor.rows(size),
    _FakeTensor.rows(size),
    _FakeTensor.rows(size),
    _FakeTensor.rows(size),
    _FakeTensor.rows(size),
    _FakeTensor.rows(size),
    _FakeTensor.rows(size, channels: 4),
    _FakeTensor.rows(size, channels: 4),
    _FakeTensor.rows(size, channels: 4),
    _FakeTensor.rows(size, channels: 10),
    _FakeTensor.rows(size, channels: 10),
    _FakeTensor.rows(size, channels: 10),
  ];
}

/// A raw ORT tensor only needs its [value] read by [YunetOutput.fromRaw],
/// so a fake avoids loading the native ONNX Runtime library in unit tests.
class _FakeTensor implements OrtValueTensor {
  _FakeTensor.invalid() : value = 'not a tensor';

  _FakeTensor.rows(int anchors, {int channels = 1})
    : value = [List<List<num>>.generate(anchors, (_) => List<num>.filled(channels, 0.5))];

  @override
  final Object? value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A tensor whose value read fails, to cover the parser's error wrapper.
class _ThrowingTensor implements OrtValueTensor {
  @override
  Object? get value => throw StateError('boom');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
