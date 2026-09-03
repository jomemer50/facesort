// Abstract port of src/facesort/core/face_engine.py FaceEngine
import 'dart:typed_data';
import 'models.dart';

abstract class FaceEngine {
  /// Detect faces in JPEG bytes, return Faces with embeddings.
  /// [imageId] is asset id for cache key.
  Future<List<Face>> detectBytes(Uint8List jpegBytes, String imageId);

  /// Detect from file path (for reference images / selfie)
  Future<List<Face>> detectFile(String imagePath);

  void dispose();
}

/// Stub for tests / fallback when TFLite not initialized.
class FakeFaceEngine implements FaceEngine {
  final Map<String, List<Face>> stub;
  FakeFaceEngine(this.stub);

  @override
  Future<List<Face>> detectBytes(Uint8List _, String imageId) async =>
      stub[imageId] ?? [];

  @override
  Future<List<Face>> detectFile(String path) async => stub[path] ?? [];

  @override
  void dispose() {}
}
