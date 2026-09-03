// Port of src/facesort/core/clustering.py — pure Dart, no FAISS.
// k-NN graph + union-find single linkage, fallback to DBSCAN-like behavior.
import 'dart:typed_data';
import '../config.dart';
import 'models.dart';
import 'similarity.dart';

List<int> clusterEmbeddings(
  List<Float32List> embeddings, {
  double eps = AppConfig.clusterEps,
  int minSamples = AppConfig.clusterMinSamples,
}) {
  if (embeddings.isEmpty) return [];
  if (embeddings.length == 1) return [0];

  final n = embeddings.length;
  final thr = 1.0 - eps; // cosine similarity threshold
  // Normalize copies
  final yn = embeddings.map((e) {
    final c = Float32List.fromList(e);
    l2Normalize(c);
    return c;
  }).toList();

  final k = n < AppConfig.knnK ? n : AppConfig.knnK;
  // k-NN via brute force (ok for <~3000 faces; larger could add HNSW)
  // Build parent union-find
  final parent = List<int>.generate(n, (i) => i);
  int find(int a) {
    while (parent[a] != a) {
      parent[a] = parent[parent[a]];
      a = parent[a];
    }
    return a;
  }

  void union(int a, int b) {
    final ra = find(a), rb = find(b);
    if (ra != rb) parent[rb] = ra;
  }

  for (var i = 0; i < n; i++) {
    // find top-k neighbors by similarity
    final sims = <int, double>{};
    for (var j = 0; j < n; j++) {
      if (i == j) continue;
      sims[j] = cosineSimilarity(yn[i], yn[j]);
    }
    final top = sims.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (var t = 0; t < k - 1 && t < top.length; t++) {
      if (top[t].value >= thr) union(i, top[t].key);
    }
  }

  final roots = List<int>.generate(n, find);
  final counts = <int, int>{};
  for (final r in roots) counts[r] = (counts[r] ?? 0) + 1;

  final labels = List<int>.filled(n, -1);
  final compToLabel = <int, int>{};
  var next = 0;
  for (var i = 0; i < n; i++) {
    final r = roots[i];
    if (counts[r]! < minSamples) {
      labels[i] = -1;
      continue;
    }
    compToLabel.putIfAbsent(r, () => next++);
    labels[i] = compToLabel[r]!;
  }
  return labels;
}

Map<int, List<Face>> groupByLabel(List<Face> faces, List<int> labels) {
  final groups = <int, List<Face>>{};
  for (var i = 0; i < faces.length; i++) {
    final l = labels[i];
    groups.putIfAbsent(l, () => []).add(faces[i]);
  }
  return groups;
}

int countClusters(List<int> labels) {
  final s = labels.toSet();
  s.remove(-1);
  return s.length;
}
