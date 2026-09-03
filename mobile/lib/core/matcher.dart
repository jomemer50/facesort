// Port of src/facesort/core/matcher.py PersonMatcher
import 'dart:typed_data';
import '../config.dart';
import 'models.dart';
import 'similarity.dart';

class PersonMatcher {
  final double threshold;
  final Map<String, Person> persons = {};

  PersonMatcher({this.threshold = AppConfig.matchThreshold});

  Person addPerson(String name) =>
      persons.putIfAbsent(name, () => Person(name: name));

  void removePerson(String name) => persons.remove(name);

  void clearReferences(String name) =>
      persons[name]?.referenceEmbeddings.clear();

  void addReference(String name, Float32List embedding) =>
      addPerson(name).addReference(embedding);

  /// Returns (name, score) or (null, bestScore) if below threshold.
  (String?, double) match(Float32List embedding) {
    String? bestName;
    double bestScore = -1;
    for (final entry in persons.entries) {
      final c = entry.value.centroid();
      if (c == null) continue;
      final s = cosineSimilarity(embedding, c);
      if (s > bestScore) {
        bestScore = s;
        bestName = entry.key;
      }
    }
    if (bestScore >= threshold) return (bestName, bestScore);
    return (null, bestScore);
  }

  List<(String?, double)> matchFaces(List<Face> faces) =>
      faces.map((f) => match(f.embedding)).toList();
}
