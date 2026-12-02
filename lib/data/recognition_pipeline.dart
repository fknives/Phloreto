import 'package:phloreto_face_detection/face_detection.dart';
import 'package:phloreto_storage/phloreto_storage.dart';

/// Bump this when the bundled model files or their preprocessing change.
///
/// The storage schema treats the pipeline identity as a unit:
/// changing any of these values makes existing detections and embeddings stale.
const String facePipelineVersion = '0.2.0';

/// The detector/recognizer generation stored in the app's `.phloreto` database.
const PipelineIdentity recognitionPipeline = PipelineIdentity(
  detectorModel: yunetModelName,
  detectorVersion: facePipelineVersion,
  recognizerModel: sfaceModelName,
  recognizerVersion: facePipelineVersion,
  embeddingDim: sfaceEmbeddingSize,
  alignVersion: 1,
);
