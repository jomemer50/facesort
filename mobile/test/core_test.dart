import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:facesort_mobile/core/similarity.dart';
import 'package:facesort_mobile/core/clustering.dart';
import 'package:facesort_mobile/core/matcher.dart';
import 'package:facesort_mobile/core/models.dart';

Float32List v(List<double> d) => Float32List.fromList(d);

void main(){
  test('cosine similarity',(){
    expect(cosineSimilarity(v([1,0]), v([1,0])), closeTo(1, 1e-6));
    expect(cosineSimilarity(v([1,0]), v([0,1])), closeTo(0, 1e-6));
  });
  test('mean embedding',(){
    final m = meanEmbedding([v([1,1]), v([3,3])]);
    expect(m[0], closeTo(2, 1e-6));
  });
  test('clustering two persons',(){
    // Two tight clusters + noise
    final a1=v([1,0,0]), a2=v([0.99,0.01,0]), b1=v([0,1,0]), b2=v([0,0.99,0.01]);
    final labels = clusterEmbeddings([a1,a2,b1,b2], eps:0.55, minSamples:2);
    expect(countClusters(labels), 2);
  });
  test('matcher centroid',(){
    final m = PersonMatcher(threshold: 0.45);
    m.addReference('Alice', v([1,0]));
    m.addReference('Alice', v([0.99,0.1]));
    final (name, _) = m.match(v([1,0]));
    expect(name, 'Alice');
    final (none, _)2 = m.match(v([0,1]));
    expect(none, isNull);
  });
  test('group by label',(){
    final f1=Face(bbox:[0,0,10,10], detScore:1, embedding: v([1,0]), imageId:'1');
    final f2=Face(bbox:[0,0,10,10], detScore:1, embedding: v([0,1]), imageId:'2');
    final g = groupByLabel([f1,f2],[0,1]);
    expect(g.length,2);
  });
}
