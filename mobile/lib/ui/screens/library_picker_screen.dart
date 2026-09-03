import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../services/permissions.dart';

class LibraryPickerScreen extends StatefulWidget {
  const LibraryPickerScreen({super.key});
  @override State<LibraryPickerScreen> createState() => _State();
}
class _State extends State<LibraryPickerScreen> {
  List<AssetPathEntity> albums = [];
  bool loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final ok = await Permissions.ensurePhotos();
    if (!ok) { setState(()=> loading=false); return; }
    final list = await PhotoManager.getAssetPathList(onlyAll: false, filterOption: FilterOptionGroup(imageOption: const FilterOption()));
    setState((){ albums=list; loading=false; });
  }
  @override Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (albums.isEmpty) return Scaffold(appBar: AppBar(title: const Text('Choose Library')), body: const Center(child: Text('No albums / permission denied')));
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Source')),
      body: ListView.builder(itemCount: albums.length, itemBuilder: (_, i){
        final a = albums[i];
        return FutureBuilder<int>(future: a.assetCountAsync, builder: (c,s)=> ListTile(
          title: Text(a.name), subtitle: Text('${s.data ?? 0} photos'),
          trailing: const Icon(Icons.chevron_right),
          onTap: ()=> context.push('/scan', extra: a),
        ));
      }),
    );
  }
}
