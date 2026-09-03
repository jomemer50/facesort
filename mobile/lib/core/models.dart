// Port of src/facesort/core/models.py + face_engine Face
import 'dart:typed_data';

class Face {
  /// [x1, y1, x2, y2] pixel coords in original image
  final List<double> bbox;
  final double detScore;
  final Float32List embedding; // 192 or 512-d
  final List<List<double>>? kps; // 5-point landmarks
  final String imageId; // photo_manager AssetEntity id (replaces image_path)
  final String? assetPath; // for debugging

  Face({
    required this.bbox,
    required this.detScore,
    required this.embedding,
    this.kps,
    required this.imageId,
    this.assetPath,
  });
}

class Person {
  final String name;
  final List<Float32List> referenceEmbeddings = [];
  int? clusterId;

  Person({required this.name, this.clusterId});

  void addReference(Float32List embedding) {
    referenceEmbeddings.add(embedding);
  }

  Float32List? centroid() {
    if (referenceEmbeddings.isEmpty) return null;
    final dim = referenceEmbeddings.first.length;
    final mean = Float32List(dim);
    for (final e in referenceEmbeddings) {
      for (var i = 0; i < dim; i++) mean[i] += e[i];
    }
    for (var i = 0; i < dim; i++) mean[i] /= referenceEmbeddings.length;
    return mean;
  }
}
