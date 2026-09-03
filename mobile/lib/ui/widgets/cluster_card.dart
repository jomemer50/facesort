import 'package:flutter/material.dart';
import '../../core/models.dart';
import 'thumbnail.dart';
import 'package:photo_manager/photo_manager.dart';

class ClusterCard extends StatelessWidget {
  final int clusterId;
  final List<Face> faces;
  final TextEditingController nameCtrl;
  final bool include;
  final ValueChanged<bool?> onInclude;
  final Map<String, AssetEntity> assetCache;

  const ClusterCard({
    super.key,
    required this.clusterId,
    required this.faces,
    required this.nameCtrl,
    required this.include,
    required this.onInclude,
    required this.assetCache,
  });

  @override
  Widget build(BuildContext context) {
    final title = clusterId == -1 ? 'Unclustered (noise)' : 'Cluster $clusterId';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$title  (${faces.length} faces)', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: faces.take(8).length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final f = faces[i];
                final a = assetCache[f.imageId];
                if (a == null) return const Icon(Icons.face, size: 64);
                return AssetThumbnail(asset: a, size: 64);
              },
            ),
          ),
          Row(children: [
            Checkbox(value: include, onChanged: onInclude),
            const Text('include'),
            const SizedBox(width: 12),
            const Text('Name:'),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'Person name…'))),
          ])
        ]),
      ),
    );
  }
}
