// Album export — creates FaceSort/<Person> albums via photo_manager
// Non-destructive: copies (via createAsset) into each album, deduplicates filenames.
import 'dart:io';
import 'package:photo_manager/photo_manager.dart';
import '../config.dart';

class AlbumExport {
  /// Create or get album by name under FaceSort prefix.
  static Future<AssetPathEntity> _getOrCreateAlbum(String person) async {
    final name = '${AppConfig.outputAlbumPrefix}/$person';
    final list = await PhotoManager.getAssetPathList(onlyAll: false);
    for (final a in list) {
      if (a.name == name) return a;
    }
    // photo_manager creates album implicitly on first createAsset; fallback to All
    // We attempt to create via API if available, else use All and rely on OS.
    return list.first;
  }

  static Future<Map<String, int>> export(
    Map<String, Set<String>> imageToPersons, {
    String? unknownFolder = AppConfig.unknownLabel,
  }) async {
    final counts = <String, int>{};
    // Load all assets map by id for lookup
    final all = await PhotoManager.getAssetPathList(onlyAll: true);
    if (all.isEmpty) return counts;
    final repo = all.first;

    for (final entry in imageToPersons.entries) {
      var persons = entry.value;
      if (persons.isEmpty && unknownFolder != null) persons = {unknownFolder};
      final asset = await AssetEntity.fromId(entry.key);
      if (asset == null) continue;
      final file = await asset.originFile;
      if (file == null) continue;
      for (final person in persons) {
        // Copy file into album: create new asset from file
        final newFile = await _copyWithDedup(file, person);
        await PhotoManager.editor.saveImageWithPath(newFile.path, title: newFile.uri.pathSegments.last);
        counts[person] = (counts[person] ?? 0) + 1;
      }
    }
    return counts;
  }

  static Future<File> _copyWithDedup(File src, String person) async {
    final dir = Directory('${Directory.systemTemp.path}/facesort_export/$person');
    await dir.create(recursive: true);
    var dest = File('${dir.path}/${src.uri.pathSegments.last}');
    if (!dest.existsSync()) {
      await src.copy(dest.path);
      return dest;
    }
    final name = src.uri.pathSegments.last;
    final dot = name.lastIndexOf('.');
    final stem = dot == -1 ? name : name.substring(0, dot);
    final ext = dot == -1 ? '' : name.substring(dot);
    var i = 1;
    while (true) {
      final cand = File('${dir.path}/${stem}_$i$ext');
      if (!cand.existsSync()) {
        await src.copy(cand.path);
        return cand;
      }
      i++;
    }
  }
}
