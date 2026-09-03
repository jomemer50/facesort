import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

class AssetThumbnail extends StatelessWidget {
  final AssetEntity asset;
  final double size;
  const AssetThumbnail({super.key, required this.asset, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: asset.thumbnailDataWithSize(ThumbnailSize.square(size.toInt())),
      builder: (context, snap) {
        if (!snap.hasData || snap.data == null) {
          return SizedBox(width: size, height: size, child: const Icon(Icons.image));
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(snap.data!, width: size, height: size, fit: BoxFit.cover),
        );
      },
    );
  }
}
