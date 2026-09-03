import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../core/pipeline.dart';
import '../widgets/cluster_card.dart';

class ClusterReviewScreen extends StatefulWidget {
  final Session session;
  const ClusterReviewScreen({super.key, required this.session});
  @override State<ClusterReviewScreen> createState()=> _State();
}
class _State extends State<ClusterReviewScreen> {
  Map<int, List<dynamic>>? groups;
  final ctrls = <int, TextEditingController>{};
  final includes = <int, bool>{};
  Map<String, AssetEntity> assetCache = {};
  bool clustered=false;

  @override void initState(){ super.initState(); _cluster(); }
  Future<void> _cluster() async {
    widget.session.cluster();
    final g = widget.session.clusterGroups();
    for(final cid in g.keys){ ctrls[cid]=TextEditingController(text: cid==-1? 'Unclustered':''); includes[cid]=true; }
    // preload asset map
    for(final f in widget.session.faces){ final a=await AssetEntity.fromId(f.imageId); if(a!=null) assetCache[f.imageId]=a; }
    setState((){ groups=g; clustered=true; });
  }
  @override Widget build(BuildContext context){
    if(!clustered) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Review Clusters')),
      body: ListView(children:[
        for(final e in groups!.entries) ClusterCard(
          clusterId: e.key,
          faces: e.value.cast(),
          nameCtrl: ctrls[e.key]!,
          include: includes[e.key]!,
          onInclude: (v)=> setState(()=> includes[e.key]=v??true),
          assetCache: assetCache,
        ),
        Padding(padding: const EdgeInsets.all(16), child: FilledButton(
          onPressed: (){
            for(final cid in groups!.keys){ if(includes[cid]==true){ final name=ctrls[cid]!.text.trim(); if(name.isNotEmpty) widget.session.nameCluster(cid, name); else if(cid!=-1) widget.session.nameCluster(cid, 'Cluster $cid'); } }
            context.push('/references', extra: widget.session);
          },
          child: const Text('Next: References / Sort'),
        ))
      ]),
    );
  }
}
