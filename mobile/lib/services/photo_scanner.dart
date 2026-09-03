// Wraps photo_manager to mirror src/facesort/core/scanner.py Scanner
import 'dart:typed_data';
import 'package:photo_manager/photo_manager.dart';
import '../core/cache.dart' hide Face;
import '../core/face_engine.dart';
import '../core/models.dart';

class ScanResult {
  int scanned = 0;
  int cached = 0;
  int faces = 0;
  List<(String, String)> errors = [];
}

typedef ProgressCb = void Function(int current, int total, String assetId);
typedef CancelCb = bool Function();

class PhotoScanner {
  final FaceEngine engine;
  final FaceCache cache;
  PhotoScanner(this.engine, this.cache);

  Future<ScanResult> scan(
    List<AssetEntity> assets, {
    ProgressCb? progress,
    CancelCb? cancel,
  }) async {
    final result = ScanResult();
    final total = assets.length;
    for (var i = 0; i < total; i++) {
      if (cancel != null && cancel()) break;
      final asset = assets[i];
      try {
        final mtime =
            asset.modifiedDateTime.millisecondsSinceEpoch / 1000.0;
        List<Face> faces;
        if (await cache.isFresh(asset.id, mtime)) {
          faces = await cache.getFaces(asset.id);
          result.cached++;
        } else {
          final file = await asset.originFile;
          if (file == null) throw Exception('no file for ${asset.id}');
          final bytes = await file.readAsBytes();
          faces = await engine.detectBytes(bytes, asset.id);
          await cache.upsert(asset.id, mtime, faces);
        }
        result.faces += faces.length;
      } catch (e) {
        result.errors.add((asset.id, e.toString()));
      }
      result.scanned++;
      progress?.call(i + 1, total, asset.id);
    }
    return result;
  }

  static Future<List<AssetEntity>> loadAllImages() async {
    final albums = await PhotoManager.getAssetPathList(
        onlyAll: true, filterOption: FilterOptionGroup(imageOption: const FilterOption(sizeConstraint: SizeConstraint(ignoreSize: true))));
    if (albums.isEmpty) return [];
    final all = albums.first;
    final count = await all.assetCountAsync;
    return all.getAssetListRange(start: 0, end: count);
  }
}
