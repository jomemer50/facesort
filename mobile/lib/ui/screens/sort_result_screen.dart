import 'package:flutter/material.dart';
import '../../core/pipeline.dart';
import '../../services/album_export.dart';

class SortResultScreen extends StatefulWidget {
  final Session session;
  const SortResultScreen({super.key, required this.session});
  @override State<SortResultScreen> createState()=> _State();
}
class _State extends State<SortResultScreen> {
  Map<String,int>? counts;
  bool running=true;
  @override void initState(){ super.initState(); _run(); }
  Future<void> _run() async {
    final mapping = widget.session.buildImageToPersons({'cluster','reference'});
    if(mapping.isEmpty && widget.session.clusterNames.isEmpty && widget.session.matcher.persons.isEmpty){
      setState(()=> running=false);
      return;
    }
    final c = await AlbumExport.export(mapping);
    setState(()=> {counts=c, running=false});
  }
  @override Widget build(BuildContext context){
    if(running) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if(counts==null || counts!.isEmpty) return Scaffold(appBar: AppBar(title: const Text('Nothing to sort')), body: const Center(child: Text('No named clusters / references — name a cluster or add a reference.')));
    return Scaffold(
      appBar: AppBar(title: const Text('Sorting complete')),
      body: ListView(children:[
        for(final e in counts!.entries) ListTile(title: Text(e.key), trailing: Text('${e.value} photo(s)')),
        Padding(padding: const EdgeInsets.all(16), child: Text('Copied into albums: FaceSort/<Person>. Check Photos > Albums.', style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}
