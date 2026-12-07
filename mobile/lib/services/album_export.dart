// Album export — creates FaceSort/<Person> albums via photo_manager.
// Non-destructive: saves a copy into each person's album, with deduped filenames.
import 'dart:io';
import 'package:photo_manager/photo_manager.dart';
import '../config.dart';

class AlbumExport {
  /// Return the existing album, or create it (iOS) / let MediaStore create it
  /// via `relativePath` (Android).
  static Future<AssetPathEntity?> _getOrCreateAlbum(String person) async {
    final name = '${AppConfig.outputAlbumPrefix}/$person';
    final albums = await PhotoManager.getAssetPathList(onlyAll: false);
    for (final a in albums) {
      if (a.name == name) return a;
    }
    if (Platform.isIOS) {
      return PhotoManager.editor.darwin.createAlbum(name);
    }
    // Android: saveImageWithPath(relativePath:) creates the folder implicitly.
    return null;
  }

  static Future<Map<String, int>> export(
    Map<String, Set<String>> imageToPersons, {
    String? unknownFolder = AppConfig.unknownLabel,
  }) async {
    final counts = <String, int>{};

    for (final entry in imageToPersons.entries) {
      final asset = await AssetEntity.fromId(entry.key);
      if (asset == null) continue;
      final file = await asset.originFile;
      if (file == null) continue;

      var persons = entry.value;
      if (persons.isEmpty && unknownFolder != null) persons = {unknownFolder};

      for (final person in persons) {
        final album = await _getOrCreateAlbum(person);
        final copy = await _copyWithDedup(file, person);
        final relativePath = Platform.isAndroid
            ? 'Pictures/${AppConfig.outputAlbumPrefix}/$person'
            : null;
        try {
          final saved = await PhotoManager.editor.saveImageWithPath(
            copy.path,
            title: copy.uri.pathSegments.last,
            relativePath: relativePath,
          );
          if (album != null) {
            await PhotoManager.editor.copyAssetToPath(
              asset: saved,
              pathEntity: album,
            );
          }
          counts[person] = (counts[person] ?? 0) + 1;
        } catch (_) {
          // A single failed copy must not abort sorting the rest of the library.
        }
      }
    }
    return counts;
  }

  static Future<File> _copyWithDedup(File src, String person) async {
    final dir = Directory('${Directory.systemTemp.path}/facesort_export/$person');
    await dir.create(recursive: true);
    final name = src.uri.pathSegments.last;
    var dest = File('${dir.path}/$name');
    if (!dest.existsSync()) {
      await src.copy(dest.path);
      return dest;
    }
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
