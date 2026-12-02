/// YuNet face detector (OpenCV Zoo).
const String yunetModelName = 'yunet_2023mar';

/// SFace face recogniser (OpenCV Zoo).
const String sfaceModelName = 'sface_2021dec';

/// Length of an SFace embedding vector.
const int sfaceEmbeddingSize = 128;

/// The package name used to namespace bundled assets.
const String _packageName = 'phloreto_face_detection';

/// Filesystem paths to the same models, relative to the package root.
const String yunetModelFile = 'assets/models/yunet_2023mar.onnx';
const String sfaceModelFile = 'assets/models/sface_2021dec.onnx';

/// Asset keys for the models bundled with this package.
const String yunetAsset = 'packages/$_packageName/$yunetModelFile';
const String sfaceAsset = 'packages/$_packageName/$sfaceModelFile';
