// Port of src/facesort/config.py + mobile tuning for small TFLite model.
class AppConfig {
  static const appName = 'FaceSort';
  // Small model (~12 MB) vs desktop buffalo_l (~330 MB)
  static const modelAsset = 'assets/models/mobile_facenet.tflite';
  static const modelInputSize = 112; // MobileFaceNet 112x112
  static const embeddingDim = 192; // 192 for mobilefacenet, 512 for buffalo_sc

  // Tuned for 192-d cosine; desktop used 0.4 for 512-d ArcFace.
  static const matchThreshold = 0.45; // cosine similarity
  static const clusterEps = 0.55; // cosine distance (1 - sim)
  static const clusterMinSamples = 2;

  static const unknownLabel = 'Unknown';
  static const outputAlbumPrefix = 'FaceSort';

  // MLKit detection
  static const detThresh = 0.5;

  // FAISS threshold port
  static const approxThreshold = 2000;
  static const knnK = 16;
}
