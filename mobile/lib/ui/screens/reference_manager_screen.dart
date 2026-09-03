import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:go_router/go_router.dart';
import '../../core/pipeline.dart';
import '../../services/permissions.dart';
import 'selfie_screen.dart';

class ReferenceManagerScreen extends StatefulWidget {
  final Session session;
  const ReferenceManagerScreen({super.key, required this.session});
  @override State<ReferenceManagerScreen> createState()=> _State();
}
class _State extends State<ReferenceManagerScreen> {
  String? selected;
  final Map<String, List<String>> refs = {}; // name -> file paths (temp)

  void _addPerson() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (_)=> AlertDialog(title: const Text('New person'), content: TextField(controller: ctrl, decoration: const InputDecoration(hintText:'Name')), actions:[TextButton(onPressed: ()=> Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: ()=> Navigator.pop(context, ctrl.text.trim()), child: const Text('Add'))]));
    if(name!=null && name.isNotEmpty){ setState((){ refs[name]=[]; widget.session.addPerson(name); selected=name; }); }
  }

  Future<void> _addReference() async {
    if(selected==null) return;
    // pick from gallery via photo_manager - simplified: pick one asset
    if(!await Permissions.ensurePhotos()) return;
    final albums = await PhotoManager.getAssetPathList(onlyAll: true);
    if(albums.isEmpty) return;
    final assets = await albums.first.getAssetListRange(start:0, end: 20);
    final picked = await showDialog<AssetEntity>(context: context, builder: (_)=> SimpleDialog(title: const Text('Pick reference'), children: [for(final a in assets) SimpleDialogOption(child: Text(a.id), onPressed: ()=> Navigator.pop(context, a))]));
    if(picked==null) return;
    final f = await picked.originFile;
    if(f==null) return;
    final n = await widget.session.addReferenceFile(selected!, f.path);
    if(n==0 && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No face detected')));
    setState(()=> refs[selected!]!.add(f.path));
  }

  @override Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(title: const Text('Reference People (optional)')),
      body: Column(children:[
        Expanded(child: ListView(children:[
          for(final e in refs.entries) ListTile(title: Text(e.key), subtitle: Text('${e.value.length} refs'), selected: selected==e.key, onTap: ()=> setState(()=> selected=e.key), trailing: IconButton(icon: const Icon(Icons.delete), onPressed: ()=> setState((){ refs.remove(e.key); widget.session.removePerson(e.key); selected=null; }))),
        ])),
        if(selected!=null) Padding(padding: const EdgeInsets.all(8), child: Text('References for $selected (${refs[selected]!.length})')),
        Row(children:[
          Expanded(child: OutlinedButton(onPressed: _addPerson, child: const Text('Add person'))),
          const SizedBox(width:8),
          Expanded(child: OutlinedButton(onPressed: selected==null? null: _addReference, child: const Text('Add reference'))),
          const SizedBox(width:8),
          Expanded(child: OutlinedButton(onPressed: selected==null? null: ()=> Navigator.push(context, MaterialPageRoute(builder: (_)=> SelfieScreen(session: widget.session, person: selected!))), child: const Text('Take selfie'))),
        ]),
        Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: FilledButton(onPressed: (){
          widget.session.buildImageToPersons({'cluster','reference'}); // warm
          context.push('/sort', extra: widget.session);
        }, child: const Text('Sort into Albums')))),
      ]),
    );
  }
}
