// Port of src/facesort/core/sorter.py — album-oriented on mobile.
// Maps imageId -> set of person names, then creates albums via AlbumExport service.
import '../config.dart';

/// Returns per-person copy counts, for UI summary (mirrors sort_images return).
Map<String, int> buildCounts(Map<String, Set<String>> imageToPersons,
    {String? unknownFolder = AppConfig.unknownLabel}) {
  final counts = <String, int>{};
  for (final entry in imageToPersons.entries) {
    var persons = entry.value;
    if (persons.isEmpty && unknownFolder != null) persons = {unknownFolder};
    for (final p in persons) {
      counts[p] = (counts[p] ?? 0) + 1;
    }
  }
  return counts;
}

/// Dedup helper: if album already contains same filename, append _1 etc.
/// Actual IO is in AlbumExport service; this is pure bookkeeping for counts preview.
String dedupName(String name, Set<String> existing) {
  if (!existing.contains(name)) return name;
  final dot = name.lastIndexOf('.');
  final stem = dot == -1 ? name : name.substring(0, dot);
  final ext = dot == -1 ? '' : name.substring(dot);
  var i = 1;
  while (true) {
    final cand = '${stem}_$i$ext';
    if (!existing.contains(cand)) return cand;
    i++;
  }
}
