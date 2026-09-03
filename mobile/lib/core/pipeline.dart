// Port of src/facesort/core/pipeline.py Session
import 'dart:typed_data';
import '../config.dart';
import 'cache.dart' hide Face;
import 'clustering.dart';
import 'face_engine.dart';
import 'matcher.dart';
import 'models.dart';
import 'similarity.dart';

class Session {
  final FaceEngine engine;
  final FaceCache cache;
  final PersonMatcher matcher;
  List<Face> faces = [];
  List<int> labels = [];
  final Map<int, String> clusterNames = {};

  Session({required this.engine, required this.cache, PersonMatcher? matcher})
      : matcher = matcher ?? PersonMatcher();

  // --- clustering (auto mode)
  List<int> cluster(
      {double eps = AppConfig.clusterEps,
      int minSamples = AppConfig.clusterMinSamples}) {
    final embs = faces.map((f) => f.embedding).toList();
    labels = clusterEmbeddings(embs, eps: eps, minSamples: minSamples);
    return labels;
  }

  Map<int, List<Face>> clusterGroups() => groupByLabel(faces, labels);

  void nameCluster(int clusterId, String name) =>
      clusterNames[clusterId] = name;

  // --- reference matching
  Person addPerson(String name) => matcher.addPerson(name);
  void removePerson(String name) => matcher.removePerson(name);
  void clearReferences(String name) => matcher.clearReferences(name);

  Future<int> addReferenceFile(String name, String imagePath) async {
    final found = await engine.detectFile(imagePath);
    for (final f in found) matcher.addReference(name, f.embedding);
    return found.length;
  }

  void addReferenceEmbedding(String name, Float32List embedding) =>
      matcher.addReference(name, embedding);

  // --- combine (mirrors build_image_to_persons)
  Map<String, Set<String>> buildImageToPersons(Set<String> modes) {
    final mapping = <String, Set<String>>{};

    if (modes.contains('cluster') && clusterNames.isNotEmpty) {
      // centroids from named clusters
      final centroids = <String, Float32List>{};
      for (final e in clusterNames.entries) {
        final embs = [
          for (var i = 0; i < faces.length; i++)
            if (labels[i] == e.key) faces[i].embedding
        ];
        if (embs.isNotEmpty) centroids[e.key.toString()] = meanEmbedding(embs);
        // Note: clusterId -1 noise handled via unclusteredName below
      }
      // Re-key by name string: clusterNames values are names
      final nameCentroids = <String, Float32List>{};
      for (final cid in clusterNames.keys) {
        final name = clusterNames[cid]!;
        final embs = [
          for (var i = 0; i < faces.length; i++)
            if (labels[i] == cid) faces[i].embedding
        ];
        if (embs.isNotEmpty) nameCentroids[name] = meanEmbedding(embs);
      }

      final unclusteredName = clusterNames[-1];
      for (final f in faces) {
        String? bestName;
        double bestScore = -1;
        for (final e in nameCentroids.entries) {
          if (e.key == unclusteredName) continue;
          final s = cosineSimilarity(f.embedding, e.value);
          if (s > bestScore) {
            bestScore = s;
            bestName = e.key;
          }
        }
        if (bestName != null && bestScore >= AppConfig.matchThreshold) {
          mapping.putIfAbsent(f.imageId, () => {}).add(bestName);
        } else if (unclusteredName != null) {
          mapping.putIfAbsent(f.imageId, () => {}).add(unclusteredName);
        }
      }
    }

    if (modes.contains('reference')) {
      for (final face in faces) {
        final (name, _) = matcher.match(face.embedding);
        if (name != null) {
          mapping.putIfAbsent(face.imageId, () => {}).add(name);
        }
      }
    }
    return mapping;
  }

  Future<Map<String, int>> sort(
    Set<String> modes, {
    String? unknownFolder = AppConfig.unknownLabel,
    bool dryRun = false,
  }) async {
    final mapping = buildImageToPersons(modes);
    final counts = <String, int>{};
    for (final e in mapping.entries) {
      var targets = e.value;
      if (targets.isEmpty && unknownFolder != null) targets = {unknownFolder};
      for (final p in targets) counts[p] = (counts[p] ?? 0) + 1;
    }
    // Actual album IO is delegated to AlbumExport service by caller;
    // this returns counts for UI (pure logic). See lib/services/album_export.dart
    return counts;
  }

  Future<void> close() async {}
}
