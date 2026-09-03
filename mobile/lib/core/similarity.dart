// Port of src/facesort/core/similarity.py
import 'dart:math' as math;
import 'dart:typed_data';

double cosineSimilarity(Float32List a, Float32List b) {
  double dot = 0, na = 0, nb = 0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  na = math.sqrt(na);
  nb = math.sqrt(nb);
  if (na == 0 || nb == 0) return 0.0;
  return dot / (na * nb);
}

Float32List meanEmbedding(List<Float32List> embeddings) {
  if (embeddings.isEmpty) throw ArgumentError('cannot average empty set');
  final dim = embeddings.first.length;
  final mean = Float32List(dim);
  for (final e in embeddings) {
    for (var i = 0; i < dim; i++) mean[i] += e[i];
  }
  for (var i = 0; i < dim; i++) mean[i] /= embeddings.length;
  return mean;
}

/// L2-normalize in place (needed for FAISS-like k-NN)
void l2Normalize(Float32List v) {
  double n = 0;
  for (final x in v) n += x * x;
  n = math.sqrt(n);
  if (n == 0) return;
  for (var i = 0; i < v.length; i++) v[i] /= n;
}
