// Port of src/facesort/core/cache.py FaceCache — drift/sqlite on mobile.
// Keyed by assetId + dateModified (mtime analogue for Photos).
import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'models.dart' as m;

part 'cache.g.dart';

// --- drift tables ---
class Images extends Table {
  TextColumn get assetId => text()();
  RealColumn get mtime => real()();
  RealColumn get updatedAt => real()();

  @override
  Set<Column> get primaryKey => {assetId};
}

class Faces extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get assetId => text()();
  TextColumn get bbox => text()();
  RealColumn get detScore => real()();
  TextColumn get kps => text().nullable()();
  BlobColumn get embedding => blob()();
}

@DriftDatabase(tables: [Images, Faces])
class FaceCache extends _$FaceCache {
  FaceCache(QueryExecutor e) : super(e);

  factory FaceCache.inMemory() => FaceCache(NativeDatabase.memory());
  static Future<FaceCache> openFile() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = driftRuntimeFile(p.join(dir.path, 'facesort_cache.db'));
    return FaceCache(NativeDatabase(file));
  }

  @override
  int get schemaVersion => 1;

  Future<bool> isFresh(String assetId, double mtime) async {
    final row = await (select(images)..where((t) => t.assetId.equals(assetId)))
        .getSingleOrNull();
    if (row == null) return false;
    return (row.mtime - mtime).abs() < 1e-6;
  }

  Future<void> upsert(String assetId, double mtime, List<m.Face> faceList) async {
    await batch((b) {
      b.deleteWhere(this.faces, (t) => t.assetId.equals(assetId));
      b.insert(
        images,
        ImagesCompanion(
          assetId: Value(assetId),
          mtime: Value(mtime),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch / 1000),
        ),
        mode: InsertMode.insertOrReplace,
      );
      for (final f in faceList) {
        b.insert(
          this.faces,
          FacesCompanion(
            assetId: Value(assetId),
            bbox: Value(jsonEncode(f.bbox)),
            detScore: Value(f.detScore),
            kps: Value(f.kps != null ? jsonEncode(f.kps) : null),
            embedding: Value(f.embedding.buffer.asUint8List()),
          ),
        );
      }
    });
  }

  Future<List<m.Face>> getFaces(String assetId) async {
    final rows = await (select(this.faces)
          ..where((t) => t.assetId.equals(assetId)))
        .get();
    return rows
        .map((r) => m.Face(
              bbox: (jsonDecode(r.bbox) as List).cast<double>(),
              detScore: r.detScore,
              embedding: r.embedding.buffer.asFloat32List(),
              kps: r.kps != null
                  ? (jsonDecode(r.kps!) as List)
                      .map((e) => (e as List).cast<double>())
                      .toList()
                  : null,
              imageId: r.assetId,
            ))
        .toList();
  }

  Future<List<m.Face>> iterAllFaces() async {
    final rows = await select(this.faces).get();
    return rows
        .map((r) => m.Face(
              bbox: (jsonDecode(r.bbox) as List).cast<double>(),
              detScore: r.detScore,
              embedding: r.embedding.buffer.asFloat32List(),
              kps: r.kps != null
                  ? (jsonDecode(r.kps!) as List)
                      .map((e) => (e as List).cast<double>())
                      .toList()
                  : null,
              imageId: r.assetId,
            ))
        .toList();
  }

  Future<int> countImages() async =>
      (await customSelect('SELECT COUNT(*) as c FROM images').getSingle())
          .read<int>('c');
  Future<int> countFaces() async =>
      (await customSelect('SELECT COUNT(*) as c FROM faces').getSingle())
          .read<int>('c');
}

io.File driftRuntimeFile(String path) => io.File(path);
